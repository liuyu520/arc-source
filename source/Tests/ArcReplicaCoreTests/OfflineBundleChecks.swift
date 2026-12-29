import ArcReplicaCore
import CommonCrypto
import CryptoKit
import Foundation
import SQLite3

func runOfflineBundleChecks() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("arc-bundle-\(UUID())")
    defer { try? FileManager.default.removeItem(at: root) }
    let source = root.appendingPathComponent("Arc")
    let destination = root.appendingPathComponent("Archive")
    let profile = source.appendingPathComponent("User Data/Default")
    let icons = source.appendingPathComponent("SidebarItemsFaviconCache")
    try FileManager.default.createDirectory(at: profile, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: icons, withIntermediateDirectories: true)
    try Data("sidebar".utf8).write(to: source.appendingPathComponent("StorableSidebar.json"))
    try Data("window".utf8).write(to: source.appendingPathComponent("StorableWindows.json"))
    try Data("profile".utf8).write(to: profile.appendingPathComponent("Preferences"))
    try Data([9, 8, 7]).write(to: icons.appendingPathComponent("aa"))

    let first = try ArcOfflineBundle.archive(from: source, to: destination)
    let files = try ArcOfflineBundle.relativeFiles(destination)
    check("Offline archive copies support documents", files.contains("StorableSidebar.json"))
    check("Offline archive skips the Chromium profile", !files.contains { $0.hasPrefix("User Data") })
    check("Offline archive copies icon caches", files.contains("SidebarItemsFaviconCache/aa"))
    check(
        "Offline archive counts the copied files",
        first.files == files.filter { $0 != "ArchiveManifest.json" }.count
            && files.contains("StorableWindows.json") && first.bytes > 0)
    let manifest = destination.appendingPathComponent("ArchiveManifest.json")
    check("Offline archive writes a manifest", FileManager.default.fileExists(atPath: manifest.path))
    let permissions =
        try FileManager.default.attributesOfItem(
            atPath: destination.appendingPathComponent("StorableSidebar.json").path)[.posixPermissions]
        as? Int
    check("Offline archive files are private", permissions == 0o600)

    try Data("sidebar".utf8).write(to: source.appendingPathComponent("StorableSidebar.json"))
    let second = try ArcOfflineBundle.archive(from: source, to: destination)
    check("Unchanged archive files are reused", second.reused >= 3 && second.bytes == 0)

    var overlap = false
    do { _ = try ArcOfflineBundle.archive(from: destination, to: destination) } catch { overlap = true }
    check("An archive cannot read itself as the source", overlap)
    var missing = false
    let empty = root.appendingPathComponent("Empty")
    try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
    do { _ = try ArcOfflineBundle.archive(from: empty, to: root.appendingPathComponent("Other")) } catch {
        missing = true
    }
    check("A source without the sidebar is rejected", missing)

    check(
        "Explicit environment override wins",
        ArcSourceLocator.readableDirectory(environment: [ArcSourceLocator.overrideKey: "/tmp/fixed"]).path
            .hasPrefix("/tmp/fixed"))
    let archived = ArcSourceLocator.archiveDirectory.standardizedFileURL
    check(
        "The private archive is recognised as a source",
        ArcSourceLocator.isArchivedSource(archived))

    // Arc names icon cache entries MD5(arcID); the repository must find archived PNGs.
    let iconCache = root.appendingPathComponent("Icons")
    let support = root.appendingPathComponent("Support")
    try FileManager.default.createDirectory(
        at: support.appendingPathComponent("SidebarItemsFaviconCache"), withIntermediateDirectories: true)
    let arcID = "C18B1734-CB68-4E4A-B8D1-14DE5FD2D311"
    let key = Insecure.MD5.hash(data: Data(arcID.utf8)).map { String(format: "%02x", $0) }.joined()
    try Data([4, 2]).write(to: support.appendingPathComponent("SidebarItemsFaviconCache/\(key)"))
    let repository = FaviconRepository(
        cacheDirectory: iconCache, chromiumDirectory: root,
        arcSupportDirectory: support)
    let found = await repository.data(forArcID: arcID, archived: false)
    check("Arc icon caches resolve through MD5(itemID)", found == Data([4, 2]))
    let wrongCase = await repository.data(forArcID: "not-a-uuid", archived: false)
    check("Malformed item IDs are rejected", wrongCase == nil)
    let archivedOnly = await repository.data(forArcID: arcID, archived: true)
    check("Sidebar and archive caches stay separate folders", archivedOnly == nil)

    // Chrome's macOS cookie scheme: AES-128-CBC with a PBKDF2 key and a fixed space IV.
    let password = Data("fixture-password".utf8)
    var keyBytes = [UInt8](repeating: 0, count: 16)
    _ = password.withUnsafeBytes { passwordBytes in
        "saltysalt".withCString { salt in
            CCKeyDerivationPBKDF(
                CCPBKDFAlgorithm(kCCPBKDF2), passwordBytes.bindMemory(to: CChar.self).baseAddress,
                password.count, salt, 8, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA1), 1003, &keyBytes,
                keyBytes.count)
        }
    }
    let derived = Data(keyBytes)
    // This CommonCrypto build pads only block-aligned plaintext, as Chrome itself stores it.
    let clear = Data("token-value".utf8)
    var encrypted = [UInt8](repeating: 0, count: clear.count + kCCBlockSizeAES128)
    var moved = 0
    let iv = [UInt8](repeating: 0x20, count: 16)
    let status = clear.withUnsafeBytes { clearBytes in
        derived.withUnsafeBytes { key in
            CCCrypt(
                CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES),
                UInt32(kCCOptionPKCS7Padding), key.baseAddress, key.count, iv,
                clearBytes.baseAddress, clearBytes.count, &encrypted, encrypted.count, &moved)
        }
    }
    check("Fixture encryption succeeds", status == kCCSuccess)
    let blob = Data("v10".utf8) + Data(encrypted.prefix(moved))
    check(
        "AES-GCM-free cookie payload decrypts", ArcChromiumReader.decrypt(blob, key: derived) == "token-value"
    )
    check("Unrelated prefixes are ignored", ArcChromiumReader.decrypt(Data("v11x".utf8), key: derived) == nil)

    let database = root.appendingPathComponent("Cookies")
    var connection: OpaquePointer?
    guard sqlite3_open(database.path, &connection) == SQLITE_OK, let connection else {
        throw StateError.invalid("fixture database")
    }
    let hex = blob.map { String(format: "%02x", $0) }.joined()
    let future = Int64(
        (Date().addingTimeInterval(86_400).timeIntervalSince(ArcChromiumReader.epoch) * 1_000_000))
    let sql = """
        CREATE TABLE cookies(host_key TEXT,name TEXT,encrypted_value BLOB,value TEXT,path TEXT,
            is_secure INTEGER,is_httponly INTEGER,expires_utc INTEGER);
        INSERT INTO cookies VALUES('example.test','sid',X'\(hex)','','/',1,1,\(future));
        INSERT INTO cookies VALUES('expired.test','old',X'\(hex)','','/',0,0,1);
        """
    check("Cookie fixture schema", sqlite3_exec(connection, sql, nil, nil, nil) == SQLITE_OK)
    // The reader opens the file immutably, so a live connection would hide WAL rows.
    sqlite3_close(connection)
    let read = try ArcChromiumReader.cookieRead(from: database, key: derived)
    let rows = read.rows
    check("Cookies decrypt from the database", rows.count == 1 && rows.first?.value == "token-value")
    check("Expired cookies are skipped", !rows.contains { $0.host == "expired.test" })
    check("Skipped expired cookies are counted", read.expired == 1)
    check("Cookie flags survive", rows.first?.secure == true && rows.first?.httpOnly == true)

    // The original switch state lives in Secure Preferences, not in the unpacked package.
    let secure = profile.appendingPathComponent(ArcExtensionState.fileName)
    let secureJSON = """
        {"extensions":{"settings":{
          "enabledone":{"disable_reasons":[],"state":1},
          "reasonoff":{"disable_reasons":[1],"state":1},
          "stateoff":{"state":0}
        }}}
        """
    try Data(secureJSON.utf8).write(to: secure)
    let disabled = ArcExtensionState.disabledIDs(in: profile)
    check(
        "Secure Preferences marks disabled extensions",
        disabled == ["reasonoff", "stateoff"] && !disabled.contains("enabledone"))
    try FileManager.default.removeItem(at: secure)
    check(
        "Missing Secure Preferences means nothing disabled",
        ArcExtensionState.disabledIDs(in: profile).isEmpty)

    // Boosts live in the original Local Storage LevelDB; each row is a JSON value.
    let profileRoot = root.appendingPathComponent("BoostProfile")
    let storage = profileRoot.appendingPathComponent("Local Storage/leveldb")
    try FileManager.default.createDirectory(at: storage, withIntermediateDirectories: true)
    let row = Data(
        ("{\"type\":\"edited\",\"hostPattern\":\"news.example\",\"title\":\"read\",\"data\":{"
            + "\"css\":\"body{color:red}\",\"js\":\"\"},\"isActive\":true}").utf8)
    let other = Data("{\"hostPattern\":\"off.example\",\"css\":\"h1{}\",\"isActive\":false}".utf8)
    let unrelated = Data("{\"theme\":\"dark\"}".utf8)
    // A same-shaped row outside the Boost namespace must not be imported once keyed rows exist.
    let stray = Data("{\"hostPattern\":\"stray.example\",\"css\":\"b{}\"}".utf8)
    // Real storage keys carry the Boost table name, so unrelated JSON stays distinguishable.
    let boostKey = { (name: String) in Data(("_https://arc.net\u{0}\u{1}boosts\u{0}\(name)").utf8) }
    try logFile(payloads: [
        (boostKey("news.example"), row), (boostKey("news.example"), row),
        (boostKey("off.example"), other), (Data("_https://arc.net\u{0}\u{1}theme".utf8), unrelated),
        (Data("_https://arc.net\u{0}\u{1}unrelated".utf8), stray),
    ]).write(to: storage.appendingPathComponent("000001.log"))
    let boosts = ArcBoostReader.read(from: profileRoot)
    check("Boost records parse", boosts.records.count == 2)
    check(
        "Boost host and CSS survive",
        boosts.records.contains { $0.host == "news.example" && $0.css == "body{color:red}" && $0.enabled })
    check(
        "Disabled boosts stay disabled", boosts.records.contains { $0.host == "off.example" && !$0.enabled })
    check("Duplicate storage rows collapse", boosts.records.filter { $0.host == "news.example" }.count == 1)
    check(
        "Unrelated values are ignored",
        boosts.records.allSatisfy {
            $0.host != "news.example"
                || $0.css == "body{color:red}"
        })
    check(
        "Same-shaped rows outside the Boost namespace are ignored",
        boosts.records.allSatisfy { $0.host != "stray.example" })

    // The same rows inside a Snappy-compressed SSTable exercise the real on-disk path.
    let tableRoot = root.appendingPathComponent("TableProfile")
    let tableStorage = tableRoot.appendingPathComponent("Local Storage/leveldb")
    try FileManager.default.createDirectory(at: tableStorage, withIntermediateDirectories: true)
    let tableRow = Data(
        ("{\"hostPattern\":\"table.example\",\"data\":{\"css\":\"a{}..\"},"
            + "\"isActive\":false}").utf8)
    try tableFile(values: [(Data("_https://arc.net\u{0}\u{1}boosts\u{0}table.example".utf8), tableRow)])
        .write(to: tableStorage.appendingPathComponent("000002.ldb"))
    let tableBoosts = ArcBoostReader.read(from: tableRoot)
    check("Snappy table rows decode", tableBoosts.records.first?.host == "table.example")
    check("Long CSS survives compression", tableBoosts.records.first?.css == "a{}..")
    check("Table rows keep their disabled flag", tableBoosts.records.first?.enabled == false)

    // Chromium snapshot refresh only touches the known data files.
    let live = root.appendingPathComponent("Live")
    let copy = root.appendingPathComponent("Copy")
    let liveProfile = live.appendingPathComponent("Default")
    try FileManager.default.createDirectory(
        at: liveProfile.appendingPathComponent("Extensions/abc/1.0_0"),
        withIntermediateDirectories: true)
    try Data("{}".utf8).write(to: live.appendingPathComponent("Local State"))
    try Data("prefs".utf8).write(to: liveProfile.appendingPathComponent("Preferences"))
    try Data("db".utf8).write(to: liveProfile.appendingPathComponent("History"))
    try Data("manifest".utf8).write(
        to: liveProfile.appendingPathComponent("Extensions/abc/1.0_0/manifest.json"))
    try Data("ignored".utf8).write(to: liveProfile.appendingPathComponent("Unexpected.txt"))
    let snapshot = try ArcChromiumSnapshot.refresh(from: live, to: copy, checkRunning: false)
    let copiedFiles = try ArcChromiumSnapshot.relativeFiles(copy, profiles: ["Default"])
    check("Snapshot copies profile data", copiedFiles.contains("Default/History"))
    check(
        "Snapshot copies nested extensions",
        copiedFiles.contains("Default/Extensions/abc/1.0_0/manifest.json"))
    check("Snapshot ignores unrelated files", !copiedFiles.contains("Default/Unexpected.txt"))
    check("Snapshot reports what it copied", snapshot.files == copiedFiles.count)
    try Data("db2".utf8).write(to: liveProfile.appendingPathComponent("History"))
    let refreshed = try ArcChromiumSnapshot.refresh(from: live, to: copy, checkRunning: false)
    let refreshedData = try Data(contentsOf: copy.appendingPathComponent("Default/History"))
    check("Snapshot refreshes changed files", refreshed.files == 1 && refreshedData == Data("db2".utf8))
}

/// Builds a LevelDB write batch (sequence, count, then one PUT per key/payload) inside log records.
private func logFile(payloads: [(key: Data, value: Data)]) -> Data {
    func varint(_ value: Int) -> [UInt8] {
        var value = value
        var bytes: [UInt8] = []
        repeat {
            var byte = UInt8(value & 0x7f)
            value >>= 7
            if value > 0 { byte |= 0x80 }
            bytes.append(byte)
        } while value > 0
        return bytes
    }
    // WriteBatch header: 8-byte sequence, then a fixed 4-byte little-endian count.
    var batch: [UInt8] = [0, 0, 0, 0, 0, 0, 0, 0]
    let count = payloads.count
    batch += [UInt8(count & 0xff), UInt8((count >> 8) & 0xff), UInt8((count >> 16) & 0xff), 0]
    for payload in payloads {
        batch.append(1)
        batch += varint(payload.key.count) + Array(payload.key)
        batch += varint(payload.value.count) + Array(payload.value)
    }
    var record: [UInt8] = [0, 0, 0, 0]
    record += [UInt8(batch.count & 0xff), UInt8((batch.count >> 8) & 0xff), 1]
    record += batch
    return Data(record)
}

/// Builds one uncompressed SSTable whose single compressed block holds `values`.
private func tableFile(values: [(key: Data, value: Data)]) -> Data {
    func varint(_ value: Int) -> [UInt8] {
        var value = value
        var bytes: [UInt8] = []
        repeat {
            var byte = UInt8(value & 0x7f)
            value >>= 7
            if value > 0 { byte |= 0x80 }
            bytes.append(byte)
        } while value > 0
        return bytes
    }
    // Data block with prefix-compressed entries and a restart trailer (single restart at 0).
    var block: [UInt8] = []
    var previous: [UInt8] = []
    var restarts: [Int] = []
    for (index, value) in values.enumerated() {
        let key = Array(value.key)
        var shared = 0
        while shared < min(key.count, previous.count), key[shared] == previous[shared] { shared += 1 }
        if index == 0 || shared == 0 { restarts.append(block.count) }
        block += varint(shared) + varint(key.count - shared) + varint(value.value.count)
        block += key[shared...] + Array(value.value)
        previous = key
    }
    // Restart trailer: fixed 4-byte offsets first, then the 4-byte count.
    for restart in restarts { block += [UInt8(restart & 0xff), UInt8((restart >> 8) & 0xff), 0, 0] }
    block += [UInt8(restarts.count), 0, 0, 0]
    // Wrap it with Snappy literal tags (single row splits) and the type byte + CRC.
    var compressed: [UInt8] = varint(block.count)
    var offset = 0
    while offset < block.count {
        let chunk = min(60, block.count - offset)
        compressed.append(UInt8((chunk - 1) << 2))
        compressed += block[offset..<(offset + chunk)]
        offset += chunk
    }
    // Trailer is a 4-byte CRC then the codec byte; 1 marks a Snappy payload.
    let dataBlock = compressed + [1, 0, 0, 0, 0]  // codec byte, then CRC
    // Index block: one entry pointing at the data block, then a restart trailer.
    let indexPath = 0
    let indexSize = dataBlock.count
    var index: [UInt8] = []
    // shared 0, 1 new key byte ("z"), then a 2-byte handle.
    index += varint(0) + varint(1) + varint(2) + Array("z".utf8)
    index += varint(indexPath) + varint(indexSize - 5)  // handle covers the payload only
    index += [0, 0, 0, 0, 1, 0, 0, 0]  // restart offset 0, restart count 1
    // Both blocks get the CRC-then-codec trailer; 0 keeps the index uncompressed.
    let indexBlock = index + [0, 0, 0, 0, 0]  // uncompressed index block
    var table = dataBlock
    let indexOffset = dataBlock.count
    table += indexBlock
    var footer = varint(0) + varint(0)  // metaindex handle
    footer += varint(indexOffset) + varint(indexBlock.count)
    // Footer padding brings the trailer to 40 bytes before the magic.
    footer += [UInt8](repeating: 0, count: 40 - footer.count)
    table += footer
    table += [0x57, 0xfb, 0x80, 0x8b, 0x24, 0x75, 0x47, 0xdb]
    return Data(table)
}

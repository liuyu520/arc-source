import ArcReplicaCore
import CryptoKit
import Foundation
import SQLite3

func runFaviconChecks() async throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("arc-icons-\(UUID())")
    defer { try? FileManager.default.removeItem(at: directory) }
    let chromium = directory.appendingPathComponent("User Data")
    let cache = directory.appendingPathComponent("Icons")
    func database(_ name: String, _ payload: [UInt8]) throws -> URL {
        let folder = chromium.appendingPathComponent(name)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("Favicons")
        var connection: OpaquePointer?
        guard sqlite3_open(file.path, &connection) == SQLITE_OK, let connection else {
            throw StateError.invalid("Fixture database unavailable")
        }
        defer { sqlite3_close(connection) }
        let hex = payload.map { String(format: "%02x", $0) }.joined()
        let sql = """
            CREATE TABLE icon_mapping(page_url TEXT,icon_id INTEGER);
            CREATE TABLE favicon_bitmaps(icon_id INTEGER,image_data BLOB,width INTEGER,height INTEGER);
            INSERT INTO icon_mapping VALUES('https://same.example.test/page',1);
            INSERT INTO favicon_bitmaps VALUES(1,X'\(hex)',64,64);
            """
        guard sqlite3_exec(connection, sql, nil, nil, nil) == SQLITE_OK else {
            throw StateError.invalid("Fixture schema failed")
        }
        return file
    }
    let first = try database("Default", [1, 2, 3, 4])
    _ = try database("Profile 1", [9, 8, 7, 6])
    let before = SHA256.hash(data: try Data(contentsOf: first))
    let repository = FaviconRepository(cacheDirectory: cache, chromiumDirectory: chromium)
    let profileA = UUID()
    let profileB = UUID()
    let page = URL(string: "https://same.example.test/page")!
    let a = await repository.data(for: page, profileID: profileA, chromiumProfile: "Default")
    let b = await repository.data(for: page, profileID: profileB, chromiumProfile: "Profile 1")
    check("Website icon reads the independent profile database", a == Data([1, 2, 3, 4]))
    check("Same URL has an isolated icon cache per Profile", b == Data([9, 8, 7, 6]))
    let after = SHA256.hash(data: try Data(contentsOf: first))
    check("Favicon lookup leaves its source database unchanged", before == after)
    let invalid = await repository.data(for: page, profileID: UUID(), chromiumProfile: "../Default")
    check("Favicon lookup rejects directory traversal", invalid == nil)
    let local = await repository.data(
        for: URL(fileURLWithPath: "/tmp/secret"), profileID: profileA, chromiumProfile: "Default")
    check("Local file URLs are never website-icon requests", local == nil)
    let images = try FileManager.default.contentsOfDirectory(
        at: cache.appendingPathComponent(profileA.uuidString), includingPropertiesForKeys: nil)
    let permissions =
        try FileManager.default.attributesOfItem(atPath: images[0].path)[.posixPermissions] as? Int
    check("Private icon cache files use restricted permissions", permissions == 0o600)
    try FileManager.default.removeItem(at: first)
    let reopened = FaviconRepository(cacheDirectory: cache, chromiumDirectory: chromium)
    let cached = await reopened.data(for: page, profileID: profileA, chromiumProfile: "Default")
    check("Website icons remain available from the private disk cache", cached == a)

    let fresh = URL(string: "https://live.example.test/team/page")!
    let sibling = fresh.deletingLastPathComponent()
    let root = URL(string: "https://live.example.test/")!
    let otherPort = URL(string: "https://live.example.test:8443/team")!
    let miss = await reopened.data(for: fresh, profileID: profileA, chromiumProfile: "Default")
    let live = Data([5, 6])
    let home = Data([7, 8])
    let changed = await reopened.store(live, for: fresh, profileID: profileA)
    let repeatWrite = await reopened.store(live, for: fresh, profileID: profileA)
    let hit = await reopened.data(for: fresh, profileID: profileA, chromiumProfile: "Default")
    check(
        "A live icon replaces a recent miss and identical bytes do not invalidate rows",
        miss == nil && changed?.siteRoot == root && repeatWrite == nil && hit == live)
    await reopened.store(home, for: root, profileID: profileA)
    let restored = FaviconRepository(cacheDirectory: cache, chromiumDirectory: chromium)
    let exact = await restored.data(for: fresh, profileID: profileA, chromiumProfile: nil)
    let anchor = await restored.data(
        for: URL(string: fresh.absoluteString + "#details")!, profileID: profileA, chromiumProfile: nil)
    let site = await restored.data(for: sibling, profileID: profileA, chromiumProfile: nil)
    let other = await restored.data(for: sibling, profileID: profileB, chromiumProfile: nil)
    let port = await restored.data(for: otherPort, profileID: profileA, chromiumProfile: nil)
    check(
        "Restored tabs keep exact page icons and reuse the site default only within their origin and Profile",
        exact == live && anchor == live && site == home && other == nil && port == nil)
    let rejected = await restored.store(live, for: URL(fileURLWithPath: "/tmp/icon"), profileID: profileA)
    check("Local documents cannot populate the website icon cache", rejected == nil)
}

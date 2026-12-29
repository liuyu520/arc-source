import ArcReplicaCore
import CryptoKit
import Foundation
import Security

func runCredentialChecks() async throws {
    let host = "https://accounts.example.com/login"
    let entry = Credential(
        host: "Example.COM.", username: "user@example.com", password: "secret-value")
    check("Credential host normalizes case and trailing dot", entry.host == "example.com")
    check(
        "Credential matches the saved host and its subdomains",
        entry.matches(pageHost: "example.com") && entry.matches(pageHost: "accounts.example.com"))
    check(
        "Credential does not match a sibling or a parent of a subdomain entry",
        !entry.matches(pageHost: "other.example.com")
            || Credential(host: "accounts.example.com", username: "", password: "")
                .matches(pageHost: "example.com") == false
    )
    check(
        "WWW prefix is stripped on both sides",
        Credential(host: "www.example.org", username: "", password: "")
            .matches(pageHost: "www.example.org"))
    check("Empty hosts never match", !Credential(host: "", username: "", password: "").matches(pageHost: ""))
    check(
        "URL host parses for the sample", URL(string: host)?.host == "accounts.example.com")

    let generated = PasswordGenerator.make(length: 24)
    check("Generated password honors length", generated.count == 24)
    check(
        "Generated password covers every character class",
        generated.contains(where: PasswordGenerator.lowercase.contains)
            && generated.contains(where: PasswordGenerator.uppercase.contains)
            && generated.contains(where: PasswordGenerator.digits.contains)
            && generated.contains(where: PasswordGenerator.symbols.contains))
    check(
        "Generated passwords differ", PasswordGenerator.make(length: 20) != PasswordGenerator.make(length: 20)
    )

    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("arc-vault-\(UUID())")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("vault.arcvault")
    let service = "ArcReplica.VaultChecks.\(UUID())"
    let vault = CredentialVault(file: file, keychainService: service)
    defer {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
        ]
        _ = SecItemDelete(query as CFDictionary)
    }

    let initiallyEmpty = try vault.load().isEmpty
    check("Missing vault file reads as empty", initiallyEmpty)
    try vault.save([entry])
    let blob = try Data(contentsOf: file)
    check(
        "Vault file starts with its magic header", String(decoding: blob.prefix(5), as: UTF8.self) == "ARCV1")
    check(
        "Plaintext password is absent from the encrypted file",
        !blob.contains(Data("secret-value".utf8)))
    let permission = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
    check("Vault file is private to the user", permission == 0o600)
    let restored = try vault.load()
    check("Round trip restores the entry", restored == [entry])
    let queried = try vault.matches(host: "login.example.com")
    check("Host query filters storage", queried.count == 1)

    let other = Credential(host: "unrelated.test", username: "second", password: "another")
    try vault.save([entry, other])
    let narrowed = try vault.matches(host: "example.com")
    check("Non-matching host is excluded", narrowed == [entry])

    try Data("not-a-vault".utf8).write(to: file)
    var rejected = false
    do { _ = try vault.load() } catch { rejected = true }
    check("Foreign file is rejected", rejected)

    do {
        try vault.save([entry])
        check("Unreadable vault blocks writes", false)
    } catch { check("Unreadable vault blocks writes", true) }
    let preserved = try Data(contentsOf: file)
    check("Rejected save preserves original bytes", preserved == Data("not-a-vault".utf8))
    try blob.write(to: file)
    _ = try vault.load()
    // Second instance must reuse the stored key, not mint a new one.
    try vault.save([entry])
    let reopened = CredentialVault(file: file, keychainService: service)
    let decrypted = try reopened.load()
    check("A fresh instance decrypts with the existing key", decrypted == [entry])

    try vault.save([other])
    do {
        try reopened.save([])
        check("Stale writer rejects concurrent edits", false)
    } catch { check("Stale writer rejects concurrent edits", true) }

    let legacy = SymmetricKey(size: .bits256)
    let add: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
        kSecAttrAccount as String: "master-key-v1",
        kSecValueData as String: legacy.withUnsafeBytes { Data($0) },
    ]
    guard SecItemAdd(add as CFDictionary, nil) == errSecSuccess else {
        throw StateError.invalid("Fixture key failed")
    }
    let original =
        Data("ARCV1".utf8) + (try AES.GCM.seal(JSONEncoder().encode([entry]), using: legacy).combined!)
    try original.write(to: file)
    let migrated = try reopened.load()
    let backup = try Data(contentsOf: file.appendingPathExtension("v1-backup"))
    let reread = try vault.load()
    check(
        "Legacy vault with an existing v2 key migrates and preserves its ciphertext",
        migrated == [entry] && reread == migrated && backup == original)
    let currentKey: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service, kSecAttrAccount as String: "master-key-v2",
    ]
    guard SecItemDelete(currentKey as CFDictionary) == errSecSuccess else {
        throw StateError.invalid("Fixture cleanup failed")
    }
    do {
        _ = try reopened.load()
        check("Missing key rejects existing ciphertext", false)
    } catch {
        let status = SecItemCopyMatching(currentKey as CFDictionary, nil)
        check("An unreadable vault never generates a replacement key", status == errSecItemNotFound)
    }
    try original.write(to: file)
    let onlyLegacy = try reopened.load()
    let verifiedLegacy = try vault.load()
    check(
        "A v1-only installation creates its v2 key after decrypting the original",
        onlyLegacy == [entry] && verifiedLegacy == onlyLegacy)
    let profile = UUID()
    let site = URL(string: "https://www.example.org:443/login")!
    let scoped = Credential(
        host: "www.example.org", username: "fixture", password: "fixture",
        origin: Credential.loginOrigin(site), profileID: profile)
    check(
        "Scope preserves www, profile and nondefault ports",
        scoped.available(at: site, in: profile, manual: false)
            && !scoped.available(at: site, in: UUID(), manual: true)
            && !scoped.available(at: URL(string: "https://example.org")!, in: profile, manual: true)
            && !scoped.available(at: URL(string: "https://www.example.org:444")!, in: profile, manual: true))
    check(
        "Legacy entries require manual use and remote HTTP is excluded",
        !entry.available(at: URL(string: host)!, in: profile, manual: false)
            && entry.available(at: URL(string: host)!, in: profile, manual: true)
            && Credential.loginOrigin(URL(string: "http://example.com")) == nil)

    let http = URL(string: "http://192.0.2.42:82/login?next=home#form")!
    let httpEntry = Credential(
        host: "192.0.2.42", username: "fixture", password: "fixture",
        origin: Credential.loginOrigin(http, allowRemoteHTTP: true), profileID: profile)
    check(
        "Vault origins keep HTTP and nondefault ports for IPv4, IPv6 and domain names",
        httpEntry.origin == "http://192.0.2.42:82"
            && Credential.loginOrigin(URL(string: "http://[2001:db8::42]:8080"), allowRemoteHTTP: true)
                == "http://[2001:db8::42]:8080"
            && Credential.loginOrigin(
                URL(string: "http://Portal.Example.test:80/login"), allowRemoteHTTP: true)
                == "http://portal.example.test"
    )
    check(
        "Remote HTTP credentials require explicit fill at the same origin and profile",
        httpEntry.available(at: http, in: profile, manual: true)
            && !httpEntry.available(at: http, in: profile, manual: false)
            && !httpEntry.available(at: http, in: UUID(), manual: true)
            && !httpEntry.available(at: URL(string: "http://192.0.2.42:83")!, in: profile, manual: true)
            && !httpEntry.available(at: URL(string: "https://192.0.2.42:82")!, in: profile, manual: true)
            && !entry.available(at: URL(string: "http://accounts.example.com")!, in: profile, manual: true))
    check(
        "Vault origins reject unsupported schemes, empty hosts and invalid ports",
        [
            "ftp://example.com", "https:///login", "https://.", "http://example.com:65536",
            "http://example.com:999999999999999999999",
        ].allSatisfy {
            Credential.loginOrigin(URL(string: $0), allowRemoteHTTP: true) == nil
        })
    let redirected = CredentialSite(address: " example.test:0443/login?next=https://other.test/ ")
    check(
        "The editor defaults a host with query URLs to HTTPS and removes the default port",
        redirected?.origin == "https://example.test" && CredentialSite(address: "ftp://example.test") == nil)
    let expanded = "http://[2001:0db8:0000:0000:0000:0000:0000:0042]:8080"
    let oldIPv6 = Credential(
        host: "2001:0db8:0000:0000:0000:0000:0000:0042", username: "fixture",
        password: "fixture", origin: expanded, profileID: profile)
    let compressed = CredentialSite(address: "http://[2001:db8::42]:8080/login")!
    check(
        "Canonical IPv6 matches older full-form entries without widening their scope",
        CredentialSite(address: expanded) == compressed
            && oldIPv6.available(at: compressed, in: profile, manual: true)
            && !oldIPv6.available(at: compressed, in: profile, manual: false)
            && !oldIPv6.available(at: URL(string: "http://[2001:db8::42]:8081")!, in: profile, manual: true))
    var legacyIPv6 = entry
    legacyIPv6.host = "2001:0db8:0000:0000:0000:0000:0000:0042"
    check(
        "Legacy IPv6 host entries match equivalent HTTPS hosts only through manual fill",
        legacyIPv6.available(at: URL(string: "https://[2001:db8::42]")!, in: profile, manual: true)
            && !legacyIPv6.available(at: URL(string: "https://[2001:db8::42]")!, in: profile, manual: false)
            && !legacyIPv6.available(at: compressed, in: profile, manual: true))
    check(
        "IPv4-mapped IPv6 uses WebKit's hex origin and stays outside the automatic allowlist",
        CredentialSite(address: "http://[::ffff:127.0.0.1]:0080")?.origin == "http://[::ffff:7f00:1]"
            && Credential.loginOrigin(URL(string: "http://[::ffff:127.0.0.1]")) == nil)

    try vault.save([entry, other])
    _ = try reopened.load()
    let use = entry.updatedAt.addingTimeInterval(60)
    vault.scheduleUse(entry.id, at: use)
    vault.scheduleUse(entry.id, at: use.addingTimeInterval(-1))
    await withCheckedContinuation { continuation in
        vault.flushUses { continuation.resume() }
    }
    let withUse = try vault.load()
    check(
        "Batched use persists only the latest timestamp and preserves edit versions",
        withUse.first?.lastUsedAt == use && withUse.first?.hasSameEdit(as: entry) == true
            && withUse.last == other)
    var edited = entry
    edited.note = "Fixture edit across a usage batch"
    let committed = try reopened.save([edited, other])
    check(
        "An edit based on the previous vault version merges concurrent use metadata",
        committed.first?.lastUsedAt == use && committed.first?.note == edited.note)
    reopened.scheduleUse(other.id, at: use)
    try reopened.save([edited])
    await withCheckedContinuation { continuation in
        reopened.flushUses { continuation.resume() }
    }
    let remaining = try vault.load()
    check("A queued password use cannot restore a deleted entry", remaining.map(\.id) == [entry.id])
}

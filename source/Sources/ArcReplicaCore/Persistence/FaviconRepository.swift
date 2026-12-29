import CryptoKit
import Foundation
import SQLite3

/// Stores icons supplied by the browser and reads the independent Chromium and Arc icon caches.
public actor FaviconRepository {
    public static let maximumBytes = 2 * 1024 * 1024
    private let cacheDirectory: URL
    private let chromiumDirectory: URL
    private let arcSupportDirectory: URL
    private let queue = DispatchSerialQueue(label: "ArcReplica.FaviconRepository", qos: .utility)
    nonisolated public var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }
    private let memory = NSCache<NSString, NSData>()
    private let misses = NSCache<NSString, NSDate>()

    public init(
        cacheDirectory: URL, chromiumDirectory: URL,
        arcSupportDirectory: URL = ArcSourceLocator.archiveDirectory
    ) {
        self.cacheDirectory = cacheDirectory
        self.chromiumDirectory = chromiumDirectory
        self.arcSupportDirectory = arcSupportDirectory
        memory.totalCostLimit = 16 * 1024 * 1024
        memory.countLimit = 512
        misses.countLimit = 512
    }

    /// Arc names its per-item icon caches with `MD5(itemID)` and PNG bytes.
    /// Sidebar items and archived items use separate folders.
    public func data(forArcID id: String, archived: Bool) async -> Data? {
        guard id.range(of: "^[0-9A-Fa-f-]{36}$", options: .regularExpression) != nil else { return nil }
        return readArcCache(id: id, archived: archived)
    }

    private func readArcCache(id: String, archived: Bool) -> Data? {
        let folder = archived ? "ArchiveItemsFaviconCache" : "SidebarItemsFaviconCache"
        let hash = Insecure.MD5.hash(data: Data(id.utf8)).lowercaseHex
        let candidates = [
            arcSupportDirectory.appendingPathComponent(folder).appendingPathComponent(hash),
            ArcSourceLocator.liveDirectory.appendingPathComponent(folder).appendingPathComponent(hash),
        ]
        for file in candidates {
            if let data = try? Data(contentsOf: file), (1...Self.maximumBytes).contains(data.count) {
                return data
            }
        }
        return nil
    }

    public static func siteRoot(for page: URL) -> URL? {
        guard var parts = URLComponents(url: page, resolvingAgainstBaseURL: false),
            let scheme = parts.scheme?.lowercased(), ["http", "https"].contains(scheme),
            let host = parts.host, !host.isEmpty
        else { return nil }
        parts.scheme = scheme
        parts.host = host.lowercased()
        if parts.port == (scheme == "https" ? 443 : 80) { parts.port = nil }
        parts.user = nil
        parts.password = nil
        parts.path = "/"
        parts.query = nil
        parts.fragment = nil
        return parts.url
    }

    /// A fragment change keeps the same document and usually triggers no WebKit icon callback.
    public static func documentURL(for page: URL) -> URL {
        guard page.fragment != nil, var parts = URLComponents(url: page, resolvingAgainstBaseURL: false)
        else { return page }
        parts.fragment = nil
        return parts.url ?? page
    }

    public func data(for page: URL, profileID: UUID, chromiumProfile: String?) async -> Data? {
        guard let root = Self.siteRoot(for: page) else { return nil }
        if let name = chromiumProfile,
            name.isEmpty || name == "." || name == ".." || name != (name as NSString).lastPathComponent
                || name.contains("/")
        {
            return nil
        }
        let document = Self.documentURL(for: page)
        let exact = entry(document.absoluteString, profileID)
        if let data = cached(exact) { return data }
        // Older builds keyed disk entries by the entire URL, including the fragment.
        let original = page == document ? exact : entry(page.absoluteString, profileID)
        if page != document, let legacy = cached(original) { return legacy }
        let recentlyMissed = misses.object(forKey: original.key).map { $0.timeIntervalSinceNow > -30 }
        if let name = chromiumProfile, recentlyMissed != true {
            if let data = chromiumData(for: page, document: document, root: root, profile: name) {
                write(data, to: exact)
                return data
            }
            misses.setObject(NSDate(), forKey: original.key)
        }
        return cached(siteEntry(root, profileID))
    }

    public struct Change: Sendable {
        public let profileID: UUID
        public let page: URL
        /// Populated only when sibling pages need to re-read their fallback.
        public let siteRoot: URL?
    }

    /// An exact page icon always wins. A separate site default helps unopened sibling tabs without
    /// mistaking a subpage's icon for the homepage's own icon.
    @discardableResult public func store(_ data: Data, for page: URL, profileID: UUID) async -> Change? {
        guard (1...Self.maximumBytes).contains(data.count), let root = Self.siteRoot(for: page)
        else { return nil }
        let document = Self.documentURL(for: page)
        let exact = entry(document.absoluteString, profileID)
        let site = siteEntry(root, profileID)
        let previous = cached(exact)
        let defaultIcon = cached(site)
        let updateDefault = defaultIcon != data && (defaultIcon == nil || document == root || defaultIcon == previous)
        if previous != data { write(data, to: exact) }
        if updateDefault { write(data, to: site) }
        guard previous != data || updateDefault else { return nil }
        return Change(profileID: profileID, page: document, siteRoot: updateDefault ? root : nil)
    }

    private struct Entry {
        let key: NSString
        let file: URL
    }

    private func entry(_ value: String, _ profile: UUID) -> Entry {
        let hash = SHA256.hash(data: Data(value.utf8)).lowercaseHex
        let directory = cacheDirectory.appendingPathComponent(profile.uuidString)
        return Entry(
            key: (profile.uuidString + "/" + hash) as NSString,
            file: directory.appendingPathComponent(hash + ".image"))
    }

    private func siteEntry(_ root: URL, _ profile: UUID) -> Entry {
        entry("site:" + root.absoluteString, profile)
    }

    private func cached(_ entry: Entry) -> Data? {
        if let data = memory.object(forKey: entry.key) { return data as Data }
        guard let data = try? Data(contentsOf: entry.file), (1...Self.maximumBytes).contains(data.count)
        else { return nil }
        memory.setObject(data as NSData, forKey: entry.key, cost: data.count)
        return data
    }

    private func write(_ data: Data, to entry: Entry) {
        memory.setObject(data as NSData, forKey: entry.key, cost: data.count)
        misses.removeObject(forKey: entry.key)
        try? FileManager.default.createDirectory(
            at: entry.file.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        try? data.write(to: entry.file, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: entry.file.path)
    }

    private func chromiumData(for page: URL, document: URL, root: URL, profile name: String) -> Data? {
        let base = chromiumDirectory.resolvingSymlinksInPath().standardizedFileURL
        let database = chromiumDirectory.appendingPathComponent(name).appendingPathComponent("Favicons")
            .resolvingSymlinksInPath().standardizedFileURL
        guard database.path.hasPrefix(base.path + "/") else { return nil }
        var connection: OpaquePointer?
        guard
            sqlite3_open_v2(database.path, &connection, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, nil)
                == SQLITE_OK, let connection
        else {
            if let connection { sqlite3_close(connection) }
            return nil
        }
        defer { sqlite3_close(connection) }
        var statement: OpaquePointer?
        let sql = """
            SELECT b.image_data FROM icon_mapping m JOIN favicon_bitmaps b ON m.icon_id=b.icon_id
            WHERE m.page_url IN (?1,?2,?3) AND b.width BETWEEN 1 AND 512 AND b.height BETWEEN 1 AND 512
            ORDER BY CASE m.page_url WHEN ?1 THEN 0 WHEN ?2 THEN 1 ELSE 2 END, ABS(b.width-64), b.width DESC LIMIT 1
            """
        guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            return nil
        }
        defer { sqlite3_finalize(statement) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (index, value) in [
            page.absoluteString, document.absoluteString, root.absoluteString,
        ].enumerated() {
            _ = value.withCString { sqlite3_bind_text(statement, Int32(index + 1), $0, -1, transient) }
        }
        guard sqlite3_step(statement) == SQLITE_ROW, let bytes = sqlite3_column_blob(statement, 0) else {
            return nil
        }
        let count = Int(sqlite3_column_bytes(statement, 0))
        guard (1...Self.maximumBytes).contains(count) else { return nil }
        return Data(bytes: bytes, count: count)
    }
}

import ArcReplicaCore
import Foundation
import WebKit

/// One-time import of the original Arc data that the JSON configuration cannot carry:
/// history, saved logins, cookies, per-item icon caches and installed extensions.
/// Everything is read from the private Chromium copy (or, before it exists, from the live
/// profile) and then owned by Arc Replica; the original Arc may disappear afterwards.
enum ArcOfflineImport {
    enum Stage: String, CaseIterable {
        /// Copying the support documents and the private Chromium snapshot, not a data import.
        case archive, history, logins, cookies, icons, extensions, boosts
    }

    static func title(_ stage: Stage) -> String {
        switch stage {
        case .archive: return "正在归档原 Arc 数据"
        case .history: return "正在导入历史"
        case .logins: return "正在导入密码"
        case .cookies: return "正在导入 Cookie"
        case .icons: return "正在导入图标"
        case .extensions: return "正在导入扩展"
        case .boosts: return "正在导入 Boost"
        }
    }

    struct Report: Codable, Sendable {
        var history = 0
        var logins = 0
        var cookies = 0
        var icons = 0
        var extensions = 0
        var boosts = 0
        /// True when the source was copied. A running Arc rewrites its support documents, so the
        /// change guard can refuse the copy while the import stages still succeed.
        var archived = false
        var skipped: [String] = []
    }

    static var chromiumDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Application Support/ArcReplica/Chromium/User Data")
    }

    static var liveChromiumDirectory: URL {
        ArcSourceLocator.liveDirectory.appendingPathComponent("User Data")
    }

    static func profileDirectories(in base: URL) -> [String] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: base.path) else { return [] }
        return names.filter { $0 == "Default" || $0.hasPrefix("Profile ") }.sorted()
    }

    /// `BoostsImageCache` sits next to `User Data`, not inside a profile. The private archive
    /// has no copy (the support archive skips `User Data` only), so the live folder is the
    /// fallback while it exists.
    static func boostIconCache(near profileDirectory: URL) -> URL? {
        let files = FileManager.default
        for candidate in [
            profileDirectory.deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("BoostsImageCache"),
            ArcSourceLocator.liveDirectory.appendingPathComponent("BoostsImageCache"),
        ] where files.fileExists(atPath: candidate.path) {
            return candidate
        }
        return nil
    }

    @MainActor
    static func run(store: BrowserStore, scopes: Set<Stage> = Set(Stage.allCases)) async -> Report {
        var report = Report()
        // Prefer the private copy; fall back to the live profile before it has been cloned.
        let base =
            profileDirectories(in: chromiumDirectory).isEmpty ? liveChromiumDirectory : chromiumDirectory
        let profiles = profileDirectories(in: base)
        guard !profiles.isEmpty else {
            report.skipped.append("未找到原 Arc 的 Chromium 个人资料副本。")
            return report
        }
        // Only profile names that the imported workspace actually maps.
        let mapped = Dictionary(
            uniqueKeysWithValues: store.state.profiles.compactMap { profile in
                profile.arcProfilePath.map { ($0, profile.id) }
            })
        for name in profiles where mapped[name] != nil {
            let directory = base.appendingPathComponent(name)
            let profileID = mapped[name]!
            // Only touch the published stage when it actually changes, otherwise every profile
            // poll re-renders the progress UI.
            if scopes.contains(.history) {
                store.setOfflineStage(.history)
                report.history += await importHistory(
                    store: store, directory: directory, profileID: profileID)
            }
            // 「复用原版 Arc 的浏览器 Cookie」 off: the website stores are left alone; logins still come over.
            let wantsCookies = scopes.contains(.cookies) && store.state.arcCookiesReused
            if wantsCookies || scopes.contains(.logins) {
                do {
                    let key = try ArcChromiumReader.safeStorageKey()
                    if scopes.contains(.logins) {
                        store.setOfflineStage(.logins)
                        report.logins += await importLogins(
                            store: store, directory: directory,
                            profileID: profileID, key: key)
                    }
                    if wantsCookies {
                        // Expired rows are dropped by the reader; the count is surfaced so a
                        // lost session is explained instead of silently missing.
                        store.setOfflineStage(.cookies)
                        let read = await importCookies(
                            store: store, directory: directory,
                            profileID: profileID, key: key)
                        report.cookies += read.added
                        if read.expired > 0 {
                            report.skipped.append(
                                "已跳过 \(read.expired) 条早已过期的 Cookie；对应站点需重新登录。")
                        }
                    }
                } catch {
                    report.skipped.append("解密登录数据失败：\(error.localizedDescription)")
                }
            }
            if scopes.contains(.icons) {
                store.setOfflineStage(.icons)
                report.icons += await importIcons(store: store, directory: directory)
            }
            if scopes.contains(.extensions) {
                store.setOfflineStage(.extensions)
                report.extensions += await importExtensions(
                    store: store, directory: directory, profileID: profileID)
            }
            if scopes.contains(.boosts) {
                store.setOfflineStage(.boosts)
                report.boosts += await importBoosts(
                    store: store, directory: directory, iconCache: boostIconCache(near: directory))
            }
        }
        return report
    }

    // MARK: history

    @MainActor
    static func importHistory(store: BrowserStore, directory: URL, profileID: UUID) async -> Int {
        let database = directory.appendingPathComponent("History")
        guard FileManager.default.fileExists(atPath: database.path),
            let rows = try? await Task.detached(
                priority: .utility,
                operation: {
                    try ArcChromiumReader.history(from: database, profilePath: directory.lastPathComponent)
                }
            ).value, !rows.isEmpty
        else { return 0 }
        // Seed once; later imports only add URLs the session has not seen yet.
        let seeded = store.state.arcImport?.historySeededFingerprint != nil
        var existing = Set(store.state.history.filter { $0.profileID == profileID }.map(\.url))
        var added: [HistoryEntry] = []
        let limit = store.state.profiles.first { $0.id == profileID }?.historyLimitOverride ?? 1000
        for row in rows {
            guard !existing.contains(row.url) else { continue }
            existing.insert(row.url)
            added.append(
                HistoryEntry(
                    id: UUID(), profileID: profileID,
                    url: row.url, title: row.title.isEmpty ? row.url : row.title,
                    visitedAt: row.visitedAt))
            if added.count > limit { break }
        }
        guard !added.isEmpty else { return 0 }
        let applied = store.change { state in
            state.history.append(contentsOf: added)
            state.history.sort { $0.visitedAt > $1.visitedAt }
            var kept = 0
            state.history.removeAll { entry in
                guard entry.profileID == profileID else { return false }
                kept += 1
                return kept > limit
            }
            let total = (state.arcImport?.importedHistory ?? 0) + added.count
            state.arcImport?.importedHistory = total
            if state.arcImport?.historySeededFingerprint == nil {
                state.arcImport?.historySeededFingerprint = added.first?.url
            }
        }
        return applied ? added.count : 0
    }

    // MARK: logins

    @MainActor
    static func importLogins(store: BrowserStore, directory: URL, profileID: UUID, key: Data) async -> Int {
        let database = directory.appendingPathComponent("Login Data")
        guard FileManager.default.fileExists(atPath: database.path),
            let rows = try? await Task.detached(
                priority: .utility,
                operation: {
                    try ArcChromiumReader.logins(
                        from: database, key: key, profilePath: directory.lastPathComponent)
                }
            ).value, !rows.isEmpty
        else { return 0 }
        var added = 0
        let known = Set(store.credentials.all.map { $0.host + "\u{1}" + $0.username })
        var imports: [Credential] = []
        for row in rows {
            let host = Credential.normalize(row.host)
            guard !host.isEmpty, !row.password.isEmpty, !known.contains(host + "\u{1}" + row.username) else {
                continue
            }
            imports.append(
                Credential(
                    host: host, username: row.username, password: row.password,
                    note: "从原 Arc 导入", origin: row.origin, profileID: profileID,
                    createdAt: row.createdAt, updatedAt: Date(), lastUsedAt: row.lastUsedAt))
        }
        guard !imports.isEmpty else { return 0 }
        do {
            try store.credentials.merge(imports)
            added = imports.count
            let count = added
            store.change { state in
                let total = (state.arcImport?.importedLogins ?? 0) + count
                state.arcImport?.importedLogins = total
                state.arcImport?.loginsImported = true
            }
        } catch {
            store.message = "导入原 Arc 登录项失败：\(error.localizedDescription)"
        }
        return added
    }

    // MARK: cookies

    @MainActor
    static func importCookies(store: BrowserStore, directory: URL, profileID: UUID, key: Data)
        async -> (added: Int, expired: Int)
    {
        let database = directory.appendingPathComponent("Cookies")
        guard FileManager.default.fileExists(atPath: database.path),
            let read = try? await Task.detached(
                priority: .utility,
                operation: {
                    try ArcChromiumReader.cookieRead(
                        from: database, key: key, profilePath: directory.lastPathComponent)
                }
            ).value, !read.rows.isEmpty
        else { return (0, 0) }
        let dataStore = store.dataStore(profileID)
        var added = 0
        for row in read.rows {
            var properties: [HTTPCookiePropertyKey: Any] = [
                .name: row.name, .value: row.value, .path: row.path, .domain: row.host,
            ]
            if row.secure { properties[.secure] = "TRUE" }
            if let expires = row.expiresAt { properties[.expires] = expires }
            guard let cookie = HTTPCookie(properties: properties) else { continue }
            await setCookie(cookie, in: dataStore)
            added += 1
        }
        if added > 0 {
            let count = added
            store.change { state in
                let total = (state.arcImport?.importedCookies ?? 0) + count
                state.arcImport?.importedCookies = total
            }
        }
        return (added, read.expired)
    }

    static func setCookie(_ cookie: HTTPCookie, in store: WKWebsiteDataStore) async {
        await withCheckedContinuation { continuation in
            store.httpCookieStore.setCookie(cookie) { continuation.resume() }
        }
    }

    // MARK: icons

    /// Copies the per-item icon PNGs into the session-owned icon field so they survive
    /// even when the Arc cache folders or the application are removed.
    @MainActor
    static func importIcons(store: BrowserStore, directory: URL) async -> Int {
        let targets =
            store.state.tabs.filter { $0.arcIcon == nil && $0.arcID != nil }
            + store.state.archive.compactMap(\.tab).filter { $0.arcIcon == nil && $0.arcID != nil }
        guard !targets.isEmpty else { return 0 }
        var resolved: [UUID: JSONValue] = [:]
        for tab in targets {
            guard let arcID = tab.arcID else { continue }
            var data = await store.favicons.data(forArcID: arcID, archived: false)
            if data == nil { data = await store.favicons.data(forArcID: arcID, archived: true) }
            guard let data, let value = try? await IconImage.importing(data: data) else { continue }
            resolved[tab.id] = value
        }
        guard !resolved.isEmpty else { return 0 }
        let applied = store.change { state in
            for i in state.tabs.indices where resolved[state.tabs[i].id] != nil {
                state.tabs[i].arcIcon = resolved[state.tabs[i].id]
            }
            for i in state.archive.indices where resolved[state.archive[i].tab.id] != nil {
                state.archive[i].tab.arcIcon = resolved[state.archive[i].tab.id]
            }
            let total = (state.arcImport?.importedIcons ?? 0) + resolved.count
            state.arcImport?.importedIcons = total
        }
        return applied ? resolved.count : 0
    }

    // MARK: boosts

    /// Recovers host CSS from the original local storage. Existing host rules are kept.
    /// `iconCache` is the profile's `../BoostsImageCache`; a record keeps its icon if matched.
    @MainActor
    static func importBoosts(store: BrowserStore, directory: URL, iconCache: URL? = nil) async -> Int {
        let profile = directory
        guard
            let result = try? await Task.detached(
                priority: .utility,
                operation: {
                    ArcBoostReader.read(from: profile, iconCacheDirectory: iconCache)
                }
            ).value, !result.records.isEmpty
        else { return 0 }
        let known = Set(store.state.boosts.map(\.host))
        let incoming = result.records.filter { !known.contains($0.host.lowercased()) }
        guard !incoming.isEmpty else { return 0 }
        let applied = store.change { state in
            for record in incoming {
                state.boosts.append(
                    Boost(host: record.host, css: record.css, enabled: record.enabled, icon: record.icon))
            }
            let total = (state.arcImport?.importedBoosts ?? 0) + incoming.count
            state.arcImport?.importedBoosts = total
        }
        if applied {
            store.applyBoosts()
        }
        return applied ? incoming.count : 0
    }

    // MARK: extensions

    /// Installs unpacked extensions from the original profile without loading the web store.
    @MainActor
    static func importExtensions(store: BrowserStore, directory: URL, profileID: UUID) async -> Int {
        guard #available(macOS 15.4, *) else { return 0 }
        let root = directory.appendingPathComponent("Extensions")
        guard let ids = try? FileManager.default.contentsOfDirectory(atPath: root.path) else { return 0 }
        let disabled = ArcExtensionState.disabledIDs(in: directory)
        let host = store.webExtensions
        var installed = 0
        for id in ids.sorted() {
            guard !host.itemNames(profile: profileID).contains(where: { $0.sourceID == id }) else { continue }
            let versionRoot = root.appendingPathComponent(id)
            guard let versions = try? FileManager.default.contentsOfDirectory(atPath: versionRoot.path),
                let newest = versions.sorted(by: { $0.compare($1, options: .numeric) == .orderedDescending })
                    .first
            else { continue }
            let package = versionRoot.appendingPathComponent(newest)
            guard FileManager.default.fileExists(atPath: package.appendingPathComponent("manifest.json").path)
            else { continue }
            do {
                if try await host.installArchived(
                    from: package, sourceID: id, profile: profileID,
                    enabled: !disabled.contains(id)) != nil
                {
                    installed += 1
                }
            } catch {
                continue
            }
        }
        if installed > 0 {
            let count = installed
            store.change { state in
                let total = (state.arcImport?.importedExtensions ?? 0) + count
                state.arcImport?.importedExtensions = total
                state.arcImport?.extensionsImported = true
            }
        }
        return installed
    }
}

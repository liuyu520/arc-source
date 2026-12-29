import CoreFoundation
import CryptoKit
import Foundation

public struct ArcImportReport: Codable, Sendable {
    public var spaces: Int
    public var tabs: Int
    public var folders: Int
    public var splitGroups: Int
    public var preservedItems: Int
    public var containerItems: Int
    public var sourceItems: Int
    public var visitedItems: Int
    public var archivedTabs: Int
    public var profiles: Int
    public var warnings: [String]
}

public struct ArcImportResult {
    public var state: BrowserState
    public var report: ArcImportReport
}

public enum ArcConfigurationImporter {
    static let documentNames = [
        "StorableSidebar.json", "StorableWindows.json", "StorableArchiveItems.json",
        "StorableArchive.json", "StorableLinkRouting.json", "StorableKeyBindings.json",
        "StorableSessionRestorationData.json", "StorableDeveloperModeState.json",
        // Optional records that only exist when the matching feature was used.
        "StorableBoostsData.json", "StorableTodosData.json", "StorableProfiles.json",
        "StorableProfileContainers.json", "StorableDownloadMetadata.json",
    ]

    /// Follows the live Arc directory while it exists, then the private offline archive.
    public static var defaultDirectory: URL {
        ArcSourceLocator.readableDirectory()
    }

    public static func read(from directory: URL = defaultDirectory, now: Date = Date()) throws
        -> ArcImportResult
    {
        var documents: [String: JSONValue] = [:]
        var hashes: [String: String] = [:]
        let decoder = JSONDecoder()
        func readDocument(_ name: String) throws -> JSONValue {
            let bytes = try Data(contentsOf: directory.appendingPathComponent(name))
            let value = try decoder.decode(JSONValue.self, from: bytes)
            hashes[name] = fingerprint(bytes)
            return value
        }
        for name in documentNames {
            guard FileManager.default.fileExists(atPath: directory.appendingPathComponent(name).path) else { continue }
            // Arc can replace an incomplete document atomically between attempts.
            do { documents[name] = try readDocument(name) }
            catch is DecodingError { documents[name] = try readDocument(name) }
        }
        guard documents["StorableSidebar.json"] != nil else {
            throw StateError.invalid("未找到 Arc 的 StorableSidebar.json")
        }
        var preferences: [String: JSONValue] = [:]
        if let fixture = try? readDocument("ArcPreferences.json") {
            preferences = fixture.object
        } else if directory.standardizedFileURL == ArcSourceLocator.liveDirectory.standardizedFileURL
            || ArcSourceLocator.isArchivedSource(directory),
            FileManager.default.fileExists(
                atPath: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
                    "Library/Preferences/company.thebrowser.Browser.plist"
                ).path)
        {
            // The archived support folder reuses `ArcPreferences.json`; keep reading the preference plist too.
            let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
                "Library/Preferences/company.thebrowser.Browser.plist")
            if let data = try? Data(contentsOf: file),
                let value = try? PropertyListSerialization.propertyList(from: data, format: nil)
                    as? [String: Any]
            {
                preferences = value.mapValues { fromFoundation($0) }
                documents["ArcPreferences.plist"] = .object(["$data": .string(data.base64EncodedString())])
                hashes["ArcPreferences.plist"] = fingerprint(data)
            }
        }
        let localData = try? Data(contentsOf: directory.appendingPathComponent("User Data/Local State"))
        let local = localData.flatMap { try? JSONDecoder().decode(JSONValue.self, from: $0) } ?? .null
        if let localData { hashes["User Data/Local State"] = fingerprint(localData) }
        var chromium: [String: JSONValue] = [:]
        let paths = Set(local["profile"]["info_cache"].object.keys).union(["Default"])
        for path in paths where !path.contains("/") && path != "." && path != ".." {
            guard let raw = try? readDocument("User Data/\(path)/Preferences") else { continue }
            // Only configuration fields. Credential, payment and account stores are not inputs.
            var value = raw.object.filter {
                [
                    "default_search_provider", "default_search_provider_data", "intl", "download", "webkit",
                    "partition", "enable_do_not_track", "extensions", "site_search_settings", "spellcheck",
                    "translate_site_blacklist", "translate_site_blocklist_with_time",
                ].contains($0.key)
            }
            value["profile"] = .object(
                raw["profile"].object.filter {
                    ["name", "default_content_setting_values", "content_settings"].contains($0.key)
                })
            chromium[path] = .object(value)
        }
        var result = try decode(
            documents: documents, preferences: preferences, chromium: chromium,
            profileInfo: local["profile"]["info_cache"], sourceDirectory: directory.path, now: now)
        result.state.arcImport?.fingerprints = hashes
        return result
    }

    public static func fingerprints(from directory: URL, names: Set<String>) throws -> [String: String] {
        var result: [String: String] = [:]
        for name in names {
            let parts = NSString(string: name).pathComponents
            guard !parts.contains(".."), !name.hasPrefix("/"),
                name.hasPrefix("Storable") || name == "ArcPreferences.plist" || name == "ArcPreferences.json"
                    || name == "User Data/Local State"
                    || (parts.count == 3 && parts[0] == "User Data" && parts[2] == "Preferences")
            else { throw StateError.invalid("配置跟随路径无效") }
            let file =
                name == "ArcPreferences.plist"
                ? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
                    "Library/Preferences/company.thebrowser.Browser.plist")
                : directory.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: file.path) {
                result[name] = fingerprint(try Data(contentsOf: file))
            }
        }
        return result
    }
    private static func fingerprint(_ data: Data) -> String {
        SHA256.hash(data: data).lowercaseHex
    }

    public static func decode(
        documents: [String: JSONValue], preferences inputPreferences: [String: JSONValue] = [:],
        chromium: [String: JSONValue] = [:], profileInfo: JSONValue = .null, sourceDirectory: String = "",
        now: Date = Date()
    ) throws -> ArcImportResult {
        var preferences = inputPreferences
        let sidebar = documents["StorableSidebar.json"] ?? .null
        guard sidebar["version"].double != nil else { throw StateError.invalid("Arc 侧栏缺少存储版本") }
        guard let global = sidebar["sidebar"]["containers"].pairs.first(where: { $0.0.object.keys.contains("global") })?.1
        else { throw StateError.invalid("Arc 配置没有 global 侧栏") }
        let items = try records(in: global["items"], named: "项目")
        let spacesByID = try records(in: global["spaces"], named: "Space")
        var spaceOrder = sidebar["firebaseSyncState"]["syncData"]["orderedSpaceIDs"]["value"].array
            .compactMap(\.string).filter { spacesByID[$0] != nil }
        var ordered = Set(spaceOrder)
        if ordered.count < spacesByID.count {
            for (key, _) in global["spaces"].pairs {
                if let id = key.string, ordered.insert(id).inserted { spaceOrder.append(id) }
            }
        }
        guard !spaceOrder.isEmpty else { throw StateError.invalid("Arc 配置没有 Space") }
        let storedThresholds = preferences["autoArchiveTimeThresholdsPerProfile"]
        let thresholds =
            storedThresholds?.string.flatMap {
                try? JSONDecoder().decode(JSONValue.self, from: Data($0.utf8))
            } ?? storedThresholds
        var profileIntervals: [String: TabArchiveInterval] = [:]
        for (reference, value) in thresholds?["thresholds"].pairs ?? [] {
            if let name = value.string, let interval = TabArchiveInterval(rawValue: name) {
                profileIntervals[profilePath(reference)] = interval
            }
        }
        let defaultInterval =
            profileIntervals["Default"]
            ?? preferences["autoArchiveTimeThreshold"]?.string.flatMap(TabArchiveInterval.init(rawValue:))
            ?? .twelveHours
        var profiles: [BrowserProfile] = []
        var profileKeys: [String: UUID] = [:]
        func profile(_ raw: JSONValue) -> UUID {
            let key = profilePath(raw)
            if let id = profileKeys[key] { return id }
            var profile = BrowserProfile(
                id: ArcIdentity.uuid("profile:" + key),
                name: profileInfo[key]["name"].string ?? (key == "Default" ? "默认" : key))
            profile.arcProfilePath = key
            profile.archiveHoursOverride = (key == "Default" ? defaultInterval : profileIntervals[key])?.hours
            profile.searchURLTemplate =
                chromium[key]?["default_search_provider_data"]["mirrored_template_url_data"]["url"].string
            profile.preferredLanguages = chromium[key]?["intl"]["selected_languages"].string
            profile.downloadDirectory = chromium[key]?["download"]["default_directory"].string
            profiles.append(profile)
            profileKeys[key] = profile.id
            return profile.id
        }
        var spaces: [Space] = []
        for id in spaceOrder {
            let raw = spacesByID[id]!
            var space = Space(
                id: ArcIdentity.uuid(id), profileID: profile(raw["profile"]),
                title: raw["title"].string
                    ?? (id == "thebrowser.company.defaultPersonalSpaceID" ? "个人" : "Space"),
                icon: iconName(raw["customInfo"]["iconType"]),
                color: colorHex(raw["customInfo"]["windowTheme"]) ?? "DBD4EF")
            space.arcID = id
            let theme = raw["customInfo"]["windowTheme"]
            let icon = raw["customInfo"]["iconType"]
            space.arcTheme = theme == .null ? nil : theme
            space.arcIcon = icon == .null ? nil : icon
            spaces.append(space)
        }
        if !profiles.contains(where: { $0.arcProfilePath == "Default" }) {
            // The source Default profile might not own a Space in this workspace.
            for i in profiles.indices where profiles[i].archiveHoursOverride == nil {
                profiles[i].archiveHoursOverride = defaultInterval.hours
            }
        }
        var state = BrowserState(profiles: profiles, spaces: spaces, currentSpaceID: spaces[0].id)
        state.splitGroups = []
        state.arcItems = []
        let windows = documents["StorableWindows.json"] ?? .null
        let focused = windows["lastFocusedSpaceID"].string
        let window =
            windows["windows"].array.first(where: { $0["focusedSpaceID"].string == focused }) ?? windows[
                "windows"
            ].array.first ?? .null
        let expanded = Set(window["expandedItems"].array.compactMap(\.string))
        let collapsed = Set(window["spacesWithCollapsedPinnedSections"].array.compactMap(\.string))
        for i in state.spaces.indices {
            state.spaces[i].pinnedSectionCollapsed =
                state.spaces[i].arcID.map { collapsed.contains($0) } ?? false
        }
        state.sidebarWidth =
            window["sidebarWidth"].double ?? windows["sidebarViewPreferences"]["sidebarWidth"].double
        let mode = window["sidebarMode"].string ?? windows["sidebarViewPreferences"]["sidebarMode"].string
        state.sidebarVisible = mode != "hidden" && mode != "noChrome"
        var visited = Set<String>()
        var active = Set<String>()
        var warnings: [String] = []
        var containerCount = 0
        func walk(
            _ identifier: String, space: Space, location: TabLocation, parent: UUID?, split: UUID? = nil,
            order: Int
        ) throws {
            guard !active.contains(identifier) else { throw StateError.invalid("Arc 侧栏层级存在环") }
            guard let raw = items[identifier] else { throw StateError.invalid("Arc 侧栏引用不存在的项目") }
            guard visited.insert(identifier).inserted else { return }
            active.insert(identifier)
            defer { active.remove(identifier) }
            let id = ArcIdentity.uuid(identifier)
            let data = raw["data"]
            let children = raw["childrenIds"].array.compactMap(\.string)
            var childParent = parent
            var childSplit: UUID?
            if data.object.keys.contains("itemContainer") {
                containerCount += 1
            } else if data.object.keys.contains("tab") {
                let source = data["tab"]
                let url = source["savedURL"].string ?? "about:blank"
                var tab = BrowserTab(
                    id: id, spaceID: space.id, profileID: space.profileID,
                    title: raw["title"].string ?? source["savedTitle"].string ?? URL(string: url)?.host
                        ?? "标签页", url: url, location: location, folderID: parent,
                    now: referenceDate(source["timeLastActiveAt"].double) ?? now)
                tab.arcID = identifier
                tab.sortIndex = order
                tab.splitGroupID = split
                tab.customTitle = raw["title"].string
                tab.importedAt = now
                tab.suspended = true
                tab.muted = source["savedMuteStatus"].string == "mute"
                let icon = source["customInfo"]["iconType"]
                tab.arcIcon = icon == .null ? nil : icon
                state.tabs.append(tab)
                return
            } else if data.object.keys.contains("list") || data.object.keys.contains("tabGroup") {
                var folder = TabFolder(
                    spaceID: space.id, title: raw["title"].string ?? data["tabGroup"]["title"].string ?? "文件夹"
                )
                folder.id = id
                folder.parentID = parent
                folder.sortIndex = order
                folder.arcID = identifier
                folder.collapsed = !expanded.contains(identifier)
                let icon = data["list"]["customInfo"]["iconType"]
                folder.arcIcon = icon == .null ? nil : icon
                state.folders.append(folder)
                childParent = id
            } else if data.object.keys.contains("splitView") {
                let source = data["splitView"]
                let factors = Dictionary(
                    uniqueKeysWithValues: source["itemWidthFactors"].pairs.compactMap { key, value in
                        key.string.flatMap { id in value.double.map { (id, $0) } }
                    })
                state.splitGroups!.append(
                    BrowserSplitGroup(
                        id: id, arcID: identifier, spaceID: space.id, profileID: space.profileID,
                        parentID: parent, title: raw["title"].string, location: location, sortIndex: order,
                        tabIDs: children.map(ArcIdentity.uuid),
                        horizontal: source["layoutOrientation"].string != "vertical",
                        widthFactors: children.map { factors[$0] ?? 1 / Double(max(1, children.count)) },
                        focusedTabID: source["focusItemID"].string.map(ArcIdentity.uuid)))
                childSplit = id
            } else {
                let kind = data.object.keys.sorted().first ?? "unknown"
                state.arcItems!.append(
                    ArcPreservedItem(
                        id: id, arcID: identifier, spaceID: space.id, parentID: parent, kind: kind,
                        title: raw["title"].string ?? data[kind]["title"].string ?? "Arc \(kind)",
                        sortIndex: order, location: location, raw: raw))
                childParent = id
            }
            for (index, child) in children.enumerated() {
                try walk(child, space: space, location: location, parent: childParent, split: childSplit, order: index)
            }
        }
        for space in state.spaces {
            let raw = spacesByID[space.arcID!]!
            let roots =
                raw["newContainerIDs"].pairs.isEmpty
                ? raw["containerIDs"].pairs : raw["newContainerIDs"].pairs
            for (key, value) in roots {
                guard let root = value.string else { continue }
                let pinned = key.string == "pinned" || key.object.keys.contains("pinned")
                try walk(root, space: space, location: pinned ? .pinned : .today, parent: nil, order: 0)
            }
        }
        for (rawProfile, root) in global["topAppsContainerIDs"].pairs {
            let pid = profile(rawProfile)
            if let space = state.spaces.first(where: { $0.profileID == pid }), let root = root.string {
                try walk(root, space: space, location: .favorite, parent: nil, order: 0)
            }
        }
        state.profiles = profiles
        let unvisited = Set(items.keys).subtracting(visited)
        guard unvisited.isEmpty else {
            throw StateError.invalid("Arc 配置有 \(unvisited.count) 个未挂到任何 Space 的项目；已停止导入，避免静默丢失")
        }
        if let focused, state.spaces.contains(where: { $0.arcID == focused }) {
            state.switchSpace(ArcIdentity.uuid(focused))
        }
        let contents = window["contents"]
        let focusedContent = contents["splitViewState"]["focusedContentID"].string
        if let selected = contents["windowContentSidebarItemMap"]["keysToValues"].pairs.first(where: {
            $0.0.string == focusedContent
        })?.1.string {
            state.select(ArcIdentity.uuid(selected), now: now)
        }
        for (key, entry) in (documents["StorableArchiveItems.json"] ?? .null)["items"].pairs {
            guard let archiveID = key.string, entry["sidebarItem"]["data"].object.keys.contains("tab") else {
                continue
            }
            let raw = entry["sidebarItem"]
            let tabData = raw["data"]["tab"]
            let rawSpace = entry["source"]["space"]["_0"].string
            let space = state.spaces.first { $0.arcID == rawSpace } ?? state.currentSpace
            let url = tabData["savedURL"].string ?? "about:blank"
            var tab = BrowserTab(
                id: ArcIdentity.uuid(raw["id"].string ?? archiveID), spaceID: space.id,
                profileID: space.profileID,
                title: raw["title"].string ?? tabData["savedTitle"].string ?? "归档标签", url: url,
                now: referenceDate(tabData["timeLastActiveAt"].double) ?? now)
            tab.arcID = raw["id"].string
            tab.customTitle = raw["title"].string
            let icon = tabData["customInfo"]["iconType"]
            tab.arcIcon = icon == .null ? nil : icon
            state.archive.append(
                ArchivedTab(
                    id: ArcIdentity.uuid(archiveID), tab: tab,
                    archivedAt: referenceDate(entry["archivedAt"].double) ?? now,
                    automatic: entry["reason"].string == "auto",
                    fromLittleArc: entry["source"].object["littleArc"] != nil ? true : nil))
        }
        state.archive.sort { $0.archivedAt > $1.archivedAt }
        if !(state.arcItems ?? []).isEmpty {
            warnings.append("Easel/非网页项目的原始配置与顺序已完整保留；WebKit 版不提供原版 Easel 编辑器。")
        }
        for (path, value) in chromium { preferences["chromium:" + path] = value }
        state.arcImport = ArcImportMetadata(
            sourceDirectory: sourceDirectory, importedAt: now, fingerprints: [:], rawDocuments: documents,
            rawPreferences: preferences, sourceItemCount: items.count, sourceSpaceCount: spaces.count,
            warnings: warnings)
        try state.validate()
        return ArcImportResult(
            state: state,
            report: ArcImportReport(
                spaces: state.spaces.count, tabs: state.tabs.count, folders: state.folders.count,
                splitGroups: state.splitGroups?.count ?? 0, preservedItems: state.arcItems?.count ?? 0,
                containerItems: containerCount, sourceItems: items.count, visitedItems: visited.count,
                archivedTabs: state.archive.count, profiles: state.profiles.count, warnings: warnings))
    }

    // Native records can be a JSON object or an ordered list of alternating keys and values.
    static func records(in raw: JSONValue, named name: String) throws -> [String: JSONValue] {
        if case .object(let records) = raw { return records }
        var records: [String: JSONValue] = [:]
        for (key, value) in raw.pairs {
            guard let id = key.string, records.updateValue(value, forKey: id) == nil else {
                throw StateError.invalid("Arc \(name) ID 重复或无效")
            }
        }
        return records
    }

    static func profilePath(_ reference: JSONValue) -> String {
        if reference["default"].bool == true { return "Default" }
        if let path = reference.string { return path }
        for key in ["profile", "custom", "id", "path"] {
            if let value = reference[key].string ?? reference[key]["_0"].string { return value }
        }
        return "Default"
    }
    static func referenceDate(_ value: Double?) -> Date? {
        value.map { Date(timeIntervalSinceReferenceDate: $0) }
    }
    static func iconName(_ value: JSONValue) -> String {
        let name = value["symbol"].string ?? value["icon"].string ?? "square.stack"
        return [
            "planet": "globe.americas", "server": "server.rack", "layers": "square.3.layers.3d",
            "code": "curlybraces", "colorPallete": "paintpalette", "grid": "square.grid.2x2",
        ][name] ?? name
    }
    static func colorHex(_ theme: JSONValue) -> String? {
        guard let color = SpaceThemeColor.backgroundColor(in: theme),
            let red = color["red"].double, let green = color["green"].double,
            let blue = color["blue"].double
        else { return nil }
        return String(
            format: "%02X%02X%02X", Int(min(1, max(0, red)) * 255), Int(min(1, max(0, green)) * 255),
            Int(min(1, max(0, blue)) * 255))
    }
    static func fromFoundation(_ value: Any) -> JSONValue {
        if let value = value as? String { return .string(value) }
        if let value = value as? Data { return .object(["$data": .string(value.base64EncodedString())]) }
        if let value = value as? Date {
            return .object(["$date": .number(value.timeIntervalSinceReferenceDate)])
        }
        if let value = value as? NSNumber {
            if CFGetTypeID(value) == CFBooleanGetTypeID() { return .bool(value.boolValue) }
            return String(cString: value.objCType).contains("f")
                || String(cString: value.objCType).contains("d")
                ? .number(value.doubleValue) : .integer(value.int64Value)
        }
        if let value = value as? [String: Any] { return .object(value.mapValues(fromFoundation)) }
        if let value = value as? [Any] { return .array(value.map(fromFoundation)) }
        return .null
    }
}

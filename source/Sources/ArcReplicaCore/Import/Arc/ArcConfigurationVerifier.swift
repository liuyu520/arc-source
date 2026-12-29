import Foundation

public struct ArcVerificationCheck: Codable, Sendable {
    public var name: String
    public var passed: Bool
    public var expected: String?
    public var observed: String?
    public var error: String?
    public var artifacts: [String]?

    public init(
        name: String, passed: Bool, expected: String? = nil, observed: String? = nil, error: String? = nil
    ) {
        self.name = name
        self.passed = passed
        self.expected = expected
        self.observed = observed
        self.error = error
    }

    private enum CodingKeys: String, CodingKey {
        case name, passed, expected, observed, error, artifacts
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(passed, forKey: .passed)
        try container.encodeIfPresent(expected, forKey: .expected)
        try container.encodeIfPresent(observed, forKey: .observed)
        try container.encodeIfPresent(error, forKey: .error)
        try container.encodeIfPresent(artifacts, forKey: .artifacts)
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        passed = try container.decode(Bool.self, forKey: .passed)
        expected = try container.decodeIfPresent(String.self, forKey: .expected)
        observed = try container.decodeIfPresent(String.self, forKey: .observed)
        error = try container.decodeIfPresent(String.self, forKey: .error)
        artifacts = try container.decodeIfPresent([String].self, forKey: .artifacts)
    }
}
public struct ArcVerificationReport: Codable, Sendable {
    public var checks: [ArcVerificationCheck]
    public var passed: Int
    public var failed: Int
    public init(checks: [ArcVerificationCheck], passed: Int, failed: Int) {
        self.checks = checks
        self.passed = passed
        self.failed = failed
    }
    public init(checks: [ArcVerificationCheck]) {
        let passed = checks.filter(\.passed).count
        self.init(checks: checks, passed: passed, failed: checks.count - passed)
    }
    public func write(
        to output: URL, formatting: JSONEncoder.OutputFormatting = [.prettyPrinted, .sortedKeys],
        options: Data.WritingOptions = []
    ) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = formatting
        try encoder.encode(self).write(to: output, options: options)
    }
}

public enum ArcConfigurationVerifier {
    public static func verify(_ state: BrowserState) throws -> ArcVerificationReport {
        guard let imported = state.arcImport else { throw StateError.invalid("状态没有 Arc 配置来源") }
        let sidebar = imported.rawDocuments["StorableSidebar.json"] ?? .null
        let global =
            sidebar["sidebar"]["containers"].pairs.first { $0.0.object.keys.contains("global") }?.1 ?? .null
        let items = try ArcConfigurationImporter.records(in: global["items"], named: "项目")
        let spaces = try ArcConfigurationImporter.records(in: global["spaces"], named: "Space")
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ condition: Bool) {
            checks.append(ArcVerificationCheck(name: name, passed: condition))
        }
        let originalTabIDs = Set(items.filter { $0.value["data"].object.keys.contains("tab") }.keys)
        let originalFolders = Set(
            items.filter {
                $0.value["data"].object.keys.contains("list")
                    || $0.value["data"].object.keys.contains("tabGroup")
            }.keys)
        let originalGroups = Set(items.filter { $0.value["data"].object.keys.contains("splitView") }.keys)
        check("All native Space IDs preserved", Set(state.spaces.compactMap(\.arcID)) == Set(spaces.keys))
        check("All native tab IDs preserved", Set(state.tabs.compactMap(\.arcID)) == originalTabIDs)
        check("All native folder IDs preserved", Set(state.folders.compactMap(\.arcID)) == originalFolders)
        check(
            "All native split group IDs preserved",
            Set((state.splitGroups ?? []).map(\.arcID)) == originalGroups)
        check(
            "Native tab URLs and custom titles preserved",
            state.tabs.allSatisfy { tab in
                guard let id = tab.arcID, let raw = items[id] else { return false }
                return tab.url == raw["data"]["tab"]["savedURL"].string
                    && tab.customTitle == raw["title"].string
                    && (tab.location == .today || tab.pinnedURL == raw["data"]["tab"]["savedURL"].string)
            })
        check(
            "Folder hierarchy preserved",
            state.folders.allSatisfy { folder in
                let sourceParent = items[folder.arcID ?? ""]?["parentID"].string
                return sourceParent.flatMap { originalFolders.contains($0) ? ArcIdentity.uuid($0) : nil }
                    == folder.parentID
            })
        check(
            "Native custom tab icons preserved",
            state.tabs.allSatisfy { tab in
                (tab.arcIcon ?? .null)
                    == (items[tab.arcID ?? ""]?["data"]["tab"]["customInfo"]["iconType"] ?? .null)
            })
        let sidebarIndex = BrowserSidebarIndex(state)
        func childrenMatch(
            _ sourceID: String, space: UUID, parent: UUID? = nil, location: TabLocation = .pinned
        ) -> Bool {
            let expected =
                items[sourceID]?["childrenIds"].array.compactMap(\.string).map(ArcIdentity.uuid) ?? []
            return sidebarIndex.entries(in: space, parentID: parent, location: location).map(\.id) == expected
        }
        var orderPass = true
        for space in state.spaces {
            let raw = spaces[space.arcID ?? ""] ?? .null
            for (kind, root) in raw["containerIDs"].pairs {
                guard let rootID = root.string else { continue }
                let location: TabLocation = kind.string == "pinned" ? .pinned : .today
                if !childrenMatch(rootID, space: space.id, location: location) {
                    orderPass = false
                }
            }
        }
        orderPass =
            orderPass
            && state.folders.allSatisfy {
                childrenMatch($0.arcID ?? "", space: $0.spaceID, parent: $0.id)
            }
        check("Root and nested item ordering preserved", orderPass)
        check(
            "Split child ordering and orientation preserved",
            (state.splitGroups ?? []).allSatisfy { group in
                let raw = items[group.arcID] ?? .null
                return group.tabIDs == raw["childrenIds"].array.compactMap(\.string).map(ArcIdentity.uuid)
                    && group.horizontal
                        == (raw["data"]["splitView"]["layoutOrientation"].string != "vertical")
            })
        check(
            "Opaque native items retained losslessly",
            (state.arcItems ?? []).allSatisfy { $0.raw == items[$0.arcID] })
        let count =
            state.tabs.count + state.folders.count + (state.splitGroups?.count ?? 0)
            + (state.arcItems?.count ?? 0)
            + items.values.filter { $0["data"].object.keys.contains("itemContainer") }.count
        check("No source sidebar item discarded", count == items.count)
        check(
            "Native themes retained losslessly",
            state.spaces.allSatisfy { space in
                let expected = spaces[space.arcID ?? ""]?["customInfo"]["windowTheme"] ?? .null
                return (space.arcTheme ?? .null) == expected
            })
        let expectedOrder = sidebar["firebaseSyncState"]["syncData"]["orderedSpaceIDs"]["value"].array
            .compactMap(\.string)
        check(
            "Space order preserved",
            expectedOrder.isEmpty || expectedOrder == state.spaces.compactMap(\.arcID))
        let windows = imported.rawDocuments["StorableWindows.json"] ?? .null
        check(
            "Focused Space preserved",
            windows["lastFocusedSpaceID"].string == nil
                || state.currentSpace.arcID == windows["lastFocusedSpaceID"].string)
        check(
            "Sidebar width preserved",
            windows["sidebarViewPreferences"]["sidebarWidth"].double == nil
                || state.sidebarWidth == windows["sidebarViewPreferences"]["sidebarWidth"].double)
        let encoded = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(BrowserState.self, from: encoded)
        check("Full state and unknown Arc fields survive JSON round trip", decoded == state)
        check("State invariants valid", (try? state.validate()) != nil)
        return ArcVerificationReport(checks: checks)
    }
}

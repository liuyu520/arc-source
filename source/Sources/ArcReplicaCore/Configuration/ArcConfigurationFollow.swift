import Foundation

public struct ArcFollowConflict: Codable, Equatable, Identifiable, Sendable {
    public var path: String
    public var id: String { path }
    public var reason: String
}

public struct ArcFollowState: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var baseline: JSONValue
    public var pendingIncoming: JSONValue?
    public var conflicts: [ArcFollowConflict]
    public var lastPulledAt: Date?
    public var sourceFingerprints: [String: String]
    public init(enabled: Bool, baseline: JSONValue, sourceFingerprints: [String: String]) {
        self.enabled = enabled
        self.baseline = baseline
        self.sourceFingerprints = sourceFingerprints
        self.conflicts = []
    }
}

public enum ArcFollowResolution { case ask, keepReplica, useArc }
public struct ArcFollowResult {
    public var state: BrowserState
    public var conflicts: [ArcFollowConflict]
    public var changed: Bool
}

/// Workspace-only projection: renderer activity, history and credentials are not sync inputs.
public struct ArcWorkspaceSnapshot: Codable, Equatable, Sendable {
    public var profiles: [BrowserProfile]
    public var spaces: [Space]
    public var spaceOrder: [UUID]
    public var tabs: [BrowserTab]
    public var folders: [TabFolder]
    public var archive: [ArchivedTab]
    public var splitGroups: [BrowserSplitGroup]
    public var preserved: [ArcPreservedItem]
    public var sidebarWidth: Double?
    public var sidebarVisible: Bool
    public var currentSpaceID: UUID
    public var selectedTabs: [String: UUID]
    public var secondaryTabID: UUID?
    public var activeSplitGroupID: UUID?
    public var splitVertical: Bool

    public init(_ state: BrowserState) {
        func byID<T: Identifiable>(_ first: T, _ second: T) -> Bool where T.ID == UUID { first.id < second.id }
        profiles = state.profiles.sorted(by: byID)
        for i in profiles.indices { profiles[i].websiteRuleVersions = nil }
        spaces = state.spaces.sorted(by: byID)
        spaceOrder = state.spaces.map(\.id)
        tabs = state.tabs.map(Self.normalized).sorted(by: byID)
        folders = state.folders.sorted(by: byID)
        archive = state.archive.map { entry in
            var copy = entry
            copy.tab = Self.normalized(copy.tab)
            return copy
        }.sorted(by: byID)
        splitGroups = (state.splitGroups ?? []).sorted(by: byID)
        preserved = (state.arcItems ?? []).sorted(by: byID)
        sidebarWidth = state.sidebarWidth
        sidebarVisible = state.sidebarVisible
        currentSpaceID = state.currentSpaceID
        selectedTabs = state.selectedTabs
        secondaryTabID = state.secondaryTabID
        activeSplitGroupID = state.activeSplitGroupID
        splitVertical = state.splitVertical
    }
    private static func normalized(_ original: BrowserTab) -> BrowserTab {
        var tab = original
        if tab.location != .today, let saved = tab.pinnedURL { tab.url = saved }
        tab.lastUsedAt = Date(timeIntervalSinceReferenceDate: 0)
        tab.suspended = true
        tab.importedAt = nil
        tab.tagged = nil
        tab.keepActive = nil
        return tab
    }
    public func json() throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: JSONEncoder().encode(self))
    }
    public static func read(_ json: JSONValue) throws -> Self {
        try JSONDecoder().decode(Self.self, from: JSONEncoder().encode(json))
    }
    public func applying(to original: BrowserState, incoming: BrowserState, now: Date) throws -> BrowserState
    {
        var state = original
        func ordered<T: Identifiable>(_ values: [T], _ incoming: [T], _ local: [T]) -> [T] {
            // Preserve incoming order, then local-only order, then unranked snapshot entries.
            var remaining = Dictionary(grouping: values, by: \.id)
            var result: [T] = []
            result.reserveCapacity(values.count)
            for order in [incoming, local] {
                for item in order {
                    if let items = remaining.removeValue(forKey: item.id) { result.append(contentsOf: items) }
                }
            }
            result.append(contentsOf: values.filter { remaining[$0.id] != nil })
            return result
        }
        let prior = BrowserStateIndex(original)
        let incomingTabs = incoming.tabs.indexedByID()
        let spacesByID = spaces.indexedByID()
        state.profiles = ordered(profiles, incoming.profiles, original.profiles)
        state.spaces = spaceOrder.compactMap { spacesByID[$0] }
        guard state.spaces.count == spaces.count else { throw StateError.invalid("Space 排序引用无效") }
        for i in state.spaces.indices {
            if let existing = prior.spaces[state.spaces[i].id] {
                state.spaces[i].pinnedSectionCollapsed = existing.pinnedSectionCollapsed
            }
        }
        state.tabs = ordered(tabs, incoming.tabs, original.tabs).map { config in
            var tab = config
            let native = incomingTabs[config.id]
            if let live = prior.tabs[config.id], live.profileID == config.profileID {
                tab.lastUsedAt = max(live.lastUsedAt, native?.lastUsedAt ?? .distantPast)
                tab.suspended = live.suspended
                tab.importedAt = live.importedAt
                if config.location != .today, config.pinnedURL == live.pinnedURL { tab.url = live.url }
            } else if let native {
                tab.lastUsedAt = native.lastUsedAt
                tab.importedAt = native.importedAt ?? now
            }
            return tab
        }
        state.folders = ordered(folders, incoming.folders, original.folders)
        for i in state.folders.indices {
            if let existing = prior.folders[state.folders[i].id] {
                state.folders[i].collapsed = existing.collapsed
            }
        }
        let archives = (original.archive + incoming.archive).indexedByID()
        state.archive = archive.map { entry in
            var copy = entry
            if let prior = archives[entry.id] {
                copy.tab.lastUsedAt = prior.tab.lastUsedAt
                copy.tab.importedAt = prior.tab.importedAt
            }
            return copy
        }.sorted { $0.archivedAt > $1.archivedAt }
        state.splitGroups = splitGroups
        state.arcItems = preserved
        // The existing window keeps its focus, panes and sidebar, even if a whole record was adopted.
        state.arcImport = incoming.arcImport
        if let first = original.arcImport?.importedAt { state.arcImport?.importedAt = first }
        if !state.spaces.contains(where: { $0.id == state.currentSpaceID }), let first = state.spaces.first {
            state.currentSpaceID = first.id
        }
        state.retainLocalHosts(from: original, indexed: prior)
        state.repairSelections()
        try state.validate()
        return state
    }
}

public enum ArcConfigurationFollow {
    static func sourceState(_ state: BrowserState) throws -> BrowserState {
        guard let source = state.arcImport else { return state }
        let chrome = Dictionary(
            uniqueKeysWithValues: source.rawPreferences.compactMap { key, value in
                key.hasPrefix("chromium:") ? (String(key.dropFirst(9)), value) : nil
            })
        let profileInfo = JSONValue.object(
            Dictionary(
                state.profiles.compactMap { p in
                    p.arcProfilePath.map { ($0, JSONValue.object(["name": .string(p.name)])) }
                }, uniquingKeysWith: { first, _ in first }))
        return try ArcConfigurationImporter.decode(
            documents: source.rawDocuments, preferences: source.rawPreferences, chromium: chrome,
            profileInfo: profileInfo, sourceDirectory: source.sourceDirectory, now: source.importedAt
        ).state
    }

    public static func start(_ state: BrowserState, enabled: Bool = true) throws -> ArcFollowState {
        let base = try sourceState(state)
        return ArcFollowState(
            enabled: enabled, baseline: try ArcWorkspaceSnapshot(base).json(),
            sourceFingerprints: state.arcImport?.fingerprints ?? [:])
    }

    public static func merge(
        local: BrowserState, incoming: BrowserState, resolution: ArcFollowResolution = .ask,
        now: Date = Date()
    ) throws -> ArcFollowResult {
        let oldFollow = try local.arcFollow ?? start(local)
        let base = oldFollow.baseline
        let ours = try ArcWorkspaceSnapshot(local).json()
        let theirs = try ArcWorkspaceSnapshot(incoming).json()
        let pendingPaths = Set(oldFollow.conflicts.map(\.path))
        // Ordinary pending conflicts have already applied all independent changes.
        // A dependency conflict instead kept the whole local tree pending validation.
        let resolvingFields = resolution != .ask && oldFollow.pendingIncoming != nil
            && !pendingPaths.contains("workspace-dependencies")
        var conflicts: [ArcFollowConflict] = []
        func join(_ parent: String, _ key: String) -> String { parent.isEmpty ? key : parent + "/" + key }
        func mergeValue(_ b: JSONValue?, _ l: JSONValue?, _ r: JSONValue?, _ path: String) -> JSONValue? {
            if l == r || Self.replicaWindow(path.split(separator: "/")) { return l }
            if resolvingFields {
                if resolution == .keepReplica { return l }
                if pendingPaths.contains(path) { return r }
                guard l != nil, r != nil,
                    path.isEmpty || pendingPaths.contains(where: { $0.hasPrefix(path + "/") })
                else { return l }
            } else {
                if r == b { return l }
                if l == b { return r }
            }
            if case .object(let lb)? = l, case .object(let rb)? = r, case .object(let bb)? = b {
                var result: [String: JSONValue] = [:]
                for key in Set(bb.keys).union(lb.keys).union(rb.keys).sorted() {
                    if let value = mergeValue(bb[key], lb[key], rb[key], join(path, key)) {
                        result[key] = value
                    }
                }
                return .object(result)
            }
            if path == "spaceOrder", let ba = b?.array, let la = l?.array, let ra = r?.array,
                ba.allSatisfy({ $0.string != nil }), la.allSatisfy({ $0.string != nil }),
                ra.allSatisfy({ $0.string != nil })
            {
                let bs = Set(ba.compactMap(\.string))
                let ls = la.compactMap(\.string)
                let rs = ra.compactMap(\.string)
                let live = Set(ls).union(rs).subtracting(bs.subtracting(ls).union(bs.subtracting(rs)))
                var edges: [String: Set<String>] = [:]
                var degree = Dictionary(uniqueKeysWithValues: live.map { ($0, 0) })
                for order in [ls, rs] {
                    let order = order.filter(live.contains)
                    for pair in zip(order, order.dropFirst()) where pair.0 != pair.1 {
                        if edges[pair.0, default: []].insert(pair.1).inserted {
                            degree[pair.1, default: 0] += 1
                        }
                    }
                }
                var values: [JSONValue] = []
                let priority = ls + rs.filter { !ls.contains($0) }
                while let next = priority.first(where: { degree[$0] == 0 }) {
                    values.append(.string(next))
                    degree.removeValue(forKey: next)
                    for dest in edges[next] ?? [] { degree[dest, default: 0] -= 1 }
                }
                if degree.isEmpty { return .array(values) }
            }
            func records(_ value: JSONValue?) -> [String: JSONValue]? {
                guard case .array(let values)? = value else { return nil }
                var records: [String: JSONValue] = [:]
                for value in values {
                    guard let id = value["id"].string, records.updateValue(value, forKey: id) == nil else {
                        return nil
                    }
                }
                return records
            }
            if let bb = records(b), let lb = records(l), let rb = records(r) {
                var values: [JSONValue] = []
                for id in Set(bb.keys).union(lb.keys).union(rb.keys).sorted() {
                    if let value = mergeValue(bb[id], lb[id], rb[id], join(path, id)) { values.append(value) }
                }
                return .array(values)
            }
            conflicts.append(
                ArcFollowConflict(
                    path: path, reason: (l == nil || r == nil) ? "一边删除，另一边修改了同一项目" : "两边修改了同一字段"))
            return resolution == .useArc ? r : l
        }
        func applyingChanges(to localSnapshot: JSONValue) throws -> BrowserState {
            let merged = mergeValue(base, localSnapshot, theirs, "") ?? localSnapshot
            return try ArcWorkspaceSnapshot.read(merged).applying(to: local, incoming: incoming, now: now)
        }
        var next: BrowserState
        do {
            next = try applyingChanges(to: ours)
        } catch {
            conflicts.append(ArcFollowConflict(path: "workspace-dependencies", reason: "两边的修改导致层级或引用冲突"))
            if resolution == .useArc {
                if resolvingFields { throw error }
                // Replay container deletions with the same reparenting rules as a local edit.
                // A still-invalid graph leaves the pending conflict intact for the user.
                let previous = try ArcWorkspaceSnapshot.read(base)
                let source = BrowserStateIndex(incoming)
                var repaired = local
                for space in previous.spaces where source.spaces[space.id] == nil {
                    repaired.deleteSpace(space.id)
                }
                for folder in previous.folders where source.folders[folder.id] == nil {
                    repaired.deleteFolder(folder.id)
                }
                for group in previous.splitGroups where source.splitGroups[group.id] == nil {
                    repaired.dissolveGroup(group.id)
                }
                next = try applyingChanges(to: ArcWorkspaceSnapshot(repaired).json())
            } else {
                next = local
            }
        }
        var follow = oldFollow
        follow.conflicts = resolution == .ask ? conflicts : []
        if resolution == .ask && !conflicts.isEmpty {
            follow.pendingIncoming = try JSONDecoder().decode(
                JSONValue.self, from: JSONEncoder().encode(incoming))
        } else {
            follow.baseline = theirs
            follow.sourceFingerprints = incoming.arcImport?.fingerprints ?? [:]
            follow.pendingIncoming = nil
            follow.lastPulledAt = now
        }
        next.arcFollow = follow
        return ArcFollowResult(state: next, conflicts: follow.conflicts, changed: next != local)
    }

    /// Chrome owned by this window, not by the Arc workspace snapshot.
    /// Choosing either version of a workspace conflict keeps this window's presentation.
    private static func replicaWindow(_ fields: [Substring]) -> Bool {
        let top = fields.first ?? ""
        if [
            "currentSpaceID", "selectedTabs", "secondaryTabID", "activeSplitGroupID", "splitVertical",
            "sidebarVisible", "sidebarWidth",
        ].contains(top) {
            return true
        }
        return fields.last == "pinnedSectionCollapsed" || fields.last == "collapsed"
    }

    public static func resolve(_ state: BrowserState, using resolution: ArcFollowResolution) throws
        -> ArcFollowResult
    {
        guard let pending = state.arcFollow?.pendingIncoming else {
            return ArcFollowResult(state: state, conflicts: [], changed: false)
        }
        let incoming = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(pending))
        return try merge(local: state, incoming: incoming, resolution: resolution)
    }
}

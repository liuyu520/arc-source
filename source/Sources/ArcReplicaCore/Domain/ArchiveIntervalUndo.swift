import Foundation

extension BrowserState {
    /// Only sweep profiles whose effective interval changes, including inheriting profiles.
    public func archiveIntervalCandidates(_ hours: Double?, profileID: UUID, now: Date = Date())
        -> [BrowserTab]
    {
        var proposed = self
        proposed.setArchiveAfterHours(hours, for: profileID)
        let affected = Set(
            profiles.map(\.id).filter {
                archiveAfterHours(for: $0) != proposed.archiveAfterHours(for: $0)
            })
        return proposed.tabsDueForArchive(now: now, profiles: affected)
    }
}

/// Records the rows affected by one settings change so unrelated edits survive undo.
public struct ArchiveIntervalUndo {
    public let profileID: UUID
    public let count: Int
    private let previousHours: Double?
    private let appliedHours: Double?
    private let entries: Set<UUID>
    private let displaced: [ArchivedTab]
    private let followingTab: [UUID: UUID]
    private let groups: [BrowserSplitGroup]
    private let remainingGroups: [UUID: BrowserSplitGroup]
    private let priorSelections: [String: UUID]

    public init(before: BrowserState, after: BrowserState, profileID: UUID, ids: Set<UUID>) {
        self.profileID = profileID
        previousHours = before.profiles.first { $0.id == profileID }?.archiveHoursOverride
        appliedHours = after.profiles.first { $0.id == profileID }?.archiveHoursOverride
        var anchors: [UUID: UUID] = [:]
        var nextSurvivor: UUID?
        for tab in before.tabs.reversed() {
            if ids.contains(tab.id) { anchors[tab.id] = nextSurvivor } else { nextSurvivor = tab.id }
        }
        followingTab = anchors
        let prior = Set(before.archive.map(\.id))
        entries = Set(after.archive.filter { ids.contains($0.tab.id) && !prior.contains($0.id) }.map(\.id))
        count = entries.count
        let retained = Set(after.archive.map(\.id))
        displaced = before.archive.filter { !retained.contains($0.id) }
        groups = (before.splitGroups ?? []).filter { !ids.isDisjoint(with: $0.tabIDs) }
        let groupIDs = Set(groups.map(\.id))
        remainingGroups = Dictionary(
            uniqueKeysWithValues: (after.splitGroups ?? [])
                .filter { groupIDs.contains($0.id) }.map { ($0.id, $0) })
        priorSelections = before.selectedTabs.filter { ids.contains($0.value) }
    }

    public func contains(archiveID: UUID) -> Bool { entries.contains(archiveID) }

    public func undo(in state: inout BrowserState, now: Date = Date()) {
        if let profile = state.profiles.first(where: { $0.id == profileID }),
            profile.archiveHoursOverride == appliedHours
        {
            state.setArchiveAfterHours(previousHours, for: profileID)
        }
        let available = Dictionary(uniqueKeysWithValues: state.spaces.map { ($0.id, $0.profileID) })
        let occupied = Set(state.tabs.map(\.id))
        let rows = state.archive.filter {
            entries.contains($0.id) && !occupied.contains($0.tab.id)
                && available[$0.tab.spaceID] == $0.tab.profileID
        }
        let restored = Set(rows.map(\.id))
        state.archive.removeAll { restored.contains($0.id) }
        let kept = Set(state.archive.map(\.id))
        state.archive += displaced.filter { !kept.contains($0.id) }
        var insertBefore: [UUID: [BrowserTab]] = [:]
        var tail: [BrowserTab] = []
        for row in rows.reversed() {
            var tab = row.tab
            tab.lastUsedAt = now
            tab.splitGroupID = nil
            if let anchor = followingTab[tab.id], occupied.contains(anchor) {
                insertBefore[anchor, default: []].append(tab)
            } else {
                tail.append(tab)
            }
        }
        state.tabs = state.tabs.flatMap { (insertBefore[$0.id] ?? []) + [$0] } + tail
        let index = BrowserStateIndex(state)
        for group in groups {
            let current = index.splitGroups[group.id]
            guard current == remainingGroups[group.id],
                group.tabIDs.allSatisfy({ id in
                    guard let tab = index.tabs[id] else { return false }
                    return tab.spaceID == group.spaceID
                        && (tab.splitGroupID == nil || tab.splitGroupID == group.id)
                })
            else { continue }
            var allGroups = state.splitGroups ?? []
            allGroups.removeAll { $0.id == group.id }
            allGroups.append(group)
            state.splitGroups = allGroups
            let members = Set(group.tabIDs)
            for i in state.tabs.indices where members.contains(state.tabs[i].id) {
                state.tabs[i].splitGroupID = group.id
            }
        }
        for (key, id) in priorSelections where state.selectedTabs[key] == nil {
            if let space = UUID(uuidString: key), index.isVisible(id, in: space) {
                state.selectedTabs[key] = id
            }
        }
    }
}

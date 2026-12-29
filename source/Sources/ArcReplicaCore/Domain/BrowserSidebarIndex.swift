import Foundation

/// Prepares each parent/location bucket once, retaining native mixed ordering and fallback ranks.
public struct BrowserSidebarIndex: Sendable {
    private struct Key: Hashable {
        let space: UUID
        let parent: UUID?
        let location: TabLocation
    }
    private let buckets: [Key: [SidebarEntry]]

    /// Only fields used to build the ordered buckets can move a sidebar row.
    public static func sameTabPositions(_ lhs: [BrowserTab], _ rhs: [BrowserTab]) -> Bool {
        guard lhs.count == rhs.count else { return false }
        return lhs.elementsEqual(rhs) { a, b in
            a.id == b.id && a.spaceID == b.spaceID && a.profileID == b.profileID
                && a.folderID == b.folderID && a.location == b.location
                && a.splitGroupID == b.splitGroupID && a.sortIndex == b.sortIndex
        }
    }

    public init(_ state: BrowserState, identities: BrowserStateIndex? = nil) {
        let tabsBySpace = identities?.tabsBySpace ?? state.tabsBySpace()
        var buckets: [Key: [SidebarEntry]] = [:]
        func add(_ entry: SidebarEntry, space: UUID, parent: UUID?, location: TabLocation) {
            buckets[Key(space: space, parent: parent, location: location), default: []].append(entry)
        }
        for space in state.spaces {
            for (rank, tab) in (tabsBySpace[space.id] ?? []).enumerated() where tab.splitGroupID == nil {
                add(
                    SidebarEntry(id: tab.id, kind: .tab, sortIndex: tab.sortIndex ?? 1_000_000 + rank),
                    space: space.id, parent: tab.folderID, location: tab.location)
            }
        }
        for (rank, folder) in state.folders.enumerated() {
            add(
                SidebarEntry(id: folder.id, kind: .folder, sortIndex: folder.sortIndex ?? 900_000 + rank),
                space: folder.spaceID, parent: folder.parentID, location: .pinned)
        }
        let profileSpaces = Dictionary(grouping: state.spaces, by: \.profileID).mapValues { $0.map(\.id) }
        for group in state.splitGroups ?? [] {
            let spaces =
                group.location == .favorite
                ? Set(profileSpaces[group.profileID] ?? []).union([group.spaceID]) : [group.spaceID]
            for space in spaces {
                add(
                    SidebarEntry(id: group.id, kind: .split, sortIndex: group.sortIndex),
                    space: space, parent: group.parentID, location: group.location)
            }
        }
        for item in state.arcItems ?? [] {
            add(
                SidebarEntry(id: item.id, kind: .preserved, sortIndex: item.sortIndex),
                space: item.spaceID, parent: item.parentID, location: item.location)
        }
        self.buckets = buckets.mapValues { entries in
            entries.sorted {
                $0.sortIndex == $1.sortIndex
                    ? $0.id < $1.id : $0.sortIndex < $1.sortIndex
            }
        }
    }

    public func entries(in spaceID: UUID, parentID: UUID? = nil, location: TabLocation = .pinned)
        -> [SidebarEntry]
    {
        buckets[Key(space: spaceID, parent: parentID, location: location)] ?? []
    }
}

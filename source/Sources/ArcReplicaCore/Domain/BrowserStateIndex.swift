import Foundation

extension Sequence where Element: Identifiable {
    /// Match first(where:) on older or unvalidated input with duplicate IDs.
    func indexedByID() -> [Element.ID: Element] {
        Dictionary(map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

/// A disposable read model. None of these maps are part of the persisted BrowserState schema.
public struct BrowserStateIndex: Sendable {
    public let profiles: [UUID: BrowserProfile]
    public let spaces: [UUID: Space]
    public let tabs: [UUID: BrowserTab]
    public let folders: [UUID: TabFolder]
    public let splitGroups: [UUID: BrowserSplitGroup]
    public let splitMembers: [UUID: Set<UUID>]
    let tabsBySpace: [UUID: [BrowserTab]]
    private let hasDuplicateIDs: Bool

    public init(_ state: BrowserState) {
        profiles = state.profiles.indexedByID()
        spaces = state.spaces.indexedByID()
        tabs = state.tabs.indexedByID()
        folders = state.folders.indexedByID()
        splitGroups = (state.splitGroups ?? []).indexedByID()
        splitMembers = splitGroups.mapValues { Set($0.tabIDs) }
        tabsBySpace = state.tabsBySpace()
        hasDuplicateIDs = tabs.count != state.tabs.count || spaces.count != state.spaces.count
    }

    public func visibleTabs(in spaceID: UUID) -> [BrowserTab] { tabsBySpace[spaceID] ?? [] }
    public func isVisible(_ tabID: UUID, in spaceID: UUID) -> Bool {
        if !hasDuplicateIDs, let space = spaces[spaceID] { return tabs[tabID]?.isVisible(in: space) == true }
        return tabsBySpace[spaceID]?.contains { $0.id == tabID } == true
    }
}

extension BrowserState {
    func tabsBySpace() -> [UUID: [BrowserTab]] {
        let profileSpaces = Dictionary(grouping: spaces, by: \.profileID)
        var result: [UUID: [BrowserTab]] = [:]
        for tab in tabs {
            if tab.location == .favorite {
                for space in profileSpaces[tab.profileID] ?? [] { result[space.id, default: []].append(tab) }
            } else {
                result[tab.spaceID, default: []].append(tab)
            }
        }
        return result
    }
}

/// Built on the first URL lookup and shared by command-bar previews and execution.
public struct TabURLIndex {
    private var snapshot: [BrowserTab]
    private var byProfile: [UUID: [String: [Int]]] = [:]

    public init(_ tabs: [BrowserTab]) {
        snapshot = tabs
        for (offset, tab) in tabs.enumerated() {
            byProfile[tab.profileID, default: [:]][BrowserState.tabURLKey(tab.url), default: []].append(offset)
        }
    }

    /// A visit, rename or pin can change which duplicate wins without changing the URL buckets.
    public mutating func updateMetadata(from tabs: [BrowserTab]) -> Bool {
        guard tabs.count == snapshot.count, snapshot.elementsEqual(tabs, by: {
            $0.profileID == $1.profileID && $0.url.utf8.elementsEqual($1.url.utf8)
        }) else { return false }
        snapshot = tabs
        return true
    }

    func tabs(profile: UUID, key: String) -> [BrowserTab] {
        byProfile[profile]?[key]?.map { snapshot[$0] } ?? []
    }
}

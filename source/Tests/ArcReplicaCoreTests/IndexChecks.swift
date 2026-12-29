import ArcReplicaCore
import Foundation

func runIndexChecks() throws {
    var state = BrowserState.fresh()
    let home = state.currentSpaceID
    let work = state.spaces[1].id
    let profileA = state.currentSpace.profileID
    let profileB = state.addProfile(name: "Index B")
    let isolated = state.addSpace(title: "Index B", profileID: profileB)
    let foreign = state.open(URL(string: "https://isolated.example.test")!)
    state.switchSpace(home)
    let own = state.open(URL(string: "https://own.example.test")!)
    state.setLocation(own, .pinned)
    let favorite = state.open(URL(string: "https://favorite.example.test")!)
    state.setLocation(favorite, .favorite)
    let index = BrowserStateIndex(state)
    let sidebar = BrowserSidebarIndex(state, identities: index)
    check("Index preserves complete tab values", index.tabs[own] == state.tab(own))
    check("Index keeps same-profile Favorites visible", index.isVisible(favorite, in: work))
    check("Index keeps Favorites out of other profiles", !index.isVisible(favorite, in: isolated))
    check("Index keeps foreign ordinary tabs out of the workspace", !index.isVisible(foreign, in: home))
    var ambiguous = state
    var duplicate = state.tab(foreign)!
    duplicate.id = own
    ambiguous.tabs.append(duplicate)
    let unvalidated = BrowserStateIndex(ambiguous)
    check("Visibility keeps all destinations of an unvalidated duplicate ID",
          unvalidated.tabs[own] == state.tab(own) && unvalidated.isVisible(own, in: isolated))
    check(
        "Fallback tab rank follows the visible list, not global storage",
        sidebar.entries(in: home).first { $0.id == own }?.sortIndex == 1_000_000)
    check(
        "Favorite rank includes preceding visible tabs",
        sidebar.entries(in: home, location: .favorite).first?.sortIndex == 1_000_001)
    check(
        "Favorite rank is computed independently per Space",
        sidebar.entries(in: work, location: .favorite).first?.sortIndex == 1_000_000)
    check(
        "Public sidebar query uses the same ordering contract",
        state.sidebarEntries(location: .favorite).map(\.id) == [favorite])

    let positions = state.tabs
    state.select(own)
    check("Selecting a tab reuses sidebar positions", BrowserSidebarIndex.sameTabPositions(positions, state.tabs))
    var reordered = state.tabs
    reordered.swapAt(0, 1)
    check("Changing fallback order invalidates sidebar positions", !BrowserSidebarIndex.sameTabPositions(positions, reordered))
    var folder = TabFolder(spaceID: home, title: "Indexed folder")
    folder.id = ArcIdentity.uuid("index-folder")
    state.folders.append(folder)
    state.move(own, to: home, folderID: folder.id)
    check("Moving a tab to a folder invalidates sidebar positions", !BrowserSidebarIndex.sameTabPositions(positions, state.tabs))
    let updated = BrowserSidebarIndex(state)
    check(
        "Folder moves rebuild the parent bucket",
        updated.entries(in: home, parentID: folder.id).map(\.id) == [own])
    check("Folder moves remove the old root entry", !updated.entries(in: home).contains { $0.id == own })
    check("Imported folder fallback order is preserved", updated.entries(in: home).first?.id == folder.id)
    check("Read model does not mutate profile identity", state.profiles.first?.id == profileA)

    state.folders = []
    for i in state.tabs.indices { state.tabs[i].folderID = nil }
    for i in 0..<1000 {
        var folder = TabFolder(spaceID: home, title: "Depth \(i)")
        folder.id = ArcIdentity.uuid("depth-\(i)")
        folder.parentID = state.folders.last?.id
        state.folders.append(folder)
    }
    check("Deep folder validation uses bounded iterative traversal", valid(state))
    state.folders[0].parentID = state.folders.last!.id
    check("Indexed validation still detects long folder cycles", !valid(state))
}

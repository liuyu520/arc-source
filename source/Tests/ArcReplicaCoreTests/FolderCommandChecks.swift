import ArcReplicaCore
import Foundation

private struct FolderCommandFailure: Error {
    let what: String
}

/// Rules behind the sidebar's folder menu: rename, sub-folder, tree toggle, delete counts and split.
func runFolderCommandChecks() throws {
    var state = BrowserState.fresh()
    let space = state.currentSpaceID
    func pinned(_ path: String, in folderID: UUID?) -> UUID {
        let id = state.open(URL(string: "https://\(path).example.test/")!)
        state.move(id, to: space, folderID: folderID)
        return id
    }
    func collapsed(_ id: UUID) -> Bool? { state.folders.first { $0.id == id }?.collapsed }

    guard let top = state.addFolder(titled: "Top", parentID: nil) else {
        throw FolderCommandFailure(what: "top folder")
    }
    state.renameFolder(top, title: "  Renamed  ")
    check(
        "Folder rename trims the new title and keeps the id",
        state.folders.first { $0.id == top }?.title == "Renamed")
    state.renameFolder(top, title: "   ")
    check(
        "Folder rename keeps the old title for a blank name",
        state.folders.first { $0.id == top }?.title == "Renamed")

    guard let child = state.addFolder(titled: "Child", parentID: top) else {
        throw FolderCommandFailure(what: "child folder")
    }
    state.setFolderCollapsed([top], true)
    guard let grandchild = state.addFolder(titled: "Grandchild", parentID: child) else {
        throw FolderCommandFailure(what: "grandchild folder")
    }
    check(
        "Sub-folder is filed under its parent",
        state.folders.first { $0.id == child }?.parentID == top
            && state.folders.first { $0.id == grandchild }?.parentID == child)
    check(
        "Sub-folder lives in the same Space as its parent",
        state.folders.allSatisfy { $0.spaceID == space })
    check(
        "Adding a sub-folder opens its parent and leaves the folders above closed",
        collapsed(child) == false && collapsed(top) == true)
    check(
        "A sub-folder needs a parent in the current Space",
        state.addFolder(titled: "Lost", parentID: UUID()) == nil && state.folders.count == 3)

    check(
        "Folder tree lists the root and every folder below it",
        state.folderTree(top) == [top, child, grandchild])
    check("Tree counts as open only when every folder is open", !state.folderTreeIsOpen(top))
    state.toggleFolderTree(top)
    check(
        "Toggle opens the whole tree when any folder is closed",
        state.folderTreeIsOpen(top) && [top, child, grandchild].allSatisfy { collapsed($0) == false })
    state.toggleFolderTree(top)
    check(
        "Toggle closes the whole tree once it is open",
        [top, child, grandchild].allSatisfy { collapsed($0) == true })
    check("Tree toggle keeps the session valid", valid(state))

    let a = pinned("a", in: top)
    _ = pinned("nested", in: grandchild)
    let b = pinned("b", in: child)
    check(
        "Folder contents count direct children only",
        state.folderContents(top).tabs == 1 && state.folderContents(top).folders == 1
            && state.folderContents(child).tabs == 1 && state.folderContents(child).folders == 1)

    let c = pinned("c", in: top)
    state.select(a)
    state.openSplit([a, b, c])
    let group = state.splitGroups?.first
    check(
        "Three tabs form a split group filed where the first tab sits",
        group?.tabIDs == [a, b, c] && group?.parentID == top && group?.location == .pinned
            && group?.widthFactors.count == 3 && group?.focusedTabID == a)
    check(
        "Split group members point at the group",
        [a, b, c].allSatisfy { state.tab($0)?.splitGroupID == group?.id })
    check(
        "Opening a split selects the group",
        state.activeSplitGroupID == group?.id && state.selectedTab?.id == a)
    check("Split group keeps the session valid", valid(state))

    state.openSplit([a, b])
    check(
        "Two tabs take the plain split and leave no group behind",
        state.splitGroups?.isEmpty == true && state.activeSplitGroupID == nil && state.secondaryTabID == b
            && state.selectedTab?.id == a && state.tab(c)?.splitGroupID == nil)
    state.openSplit([c])
    check("One tab is only selected", state.selectedTab?.id == c && state.splitGroups?.isEmpty == true)
    state.openSplit([UUID()])
    check("Unknown tabs change nothing", state.selectedTab?.id == c && state.splitGroups?.isEmpty == true)
    check("Split commands keep the session valid", valid(state))

    // The「标记与文件夹」switches. A session without them keeps the behaviour they made visible.
    let marked = pinned("marked", in: top)
    if let index = state.tabs.firstIndex(where: { $0.id == marked }) { state.tabs[index].tagged = true }
    check(
        "Tagged pages load on launch until the switch is turned off",
        state.loadsTaggedOnLaunch == nil && state.taggedPagesToLoad().contains { $0.id == marked })
    state.loadsTaggedOnLaunch = false
    check(
        "Switching the launch load off leaves the marked page out of the list",
        !state.taggedPagesLoadOnLaunch && state.taggedPagesToLoad().isEmpty
            && state.tab(marked)?.isTagged == true)
    state.loadsTaggedOnLaunch = true
    state.selectsTaggedOnHover = false
    state.newFoldersStartCollapsed = true
    let icon = JSONValue.object(["symbol": .string("book")])
    state.setIcon(icon, for: .folderDefault)
    let made = state.addFolder(titled: "Made later", parentID: nil)
    check(
        "A folder made afterwards takes the default open state and icon",
        made != nil && state.folders.first { $0.id == made }?.collapsed == true
            && state.folders.first { $0.id == made }?.arcIcon == icon)
    state.setIcon(nil, for: .folderDefault)
    let plain = state.addFolder(titled: "Made after the reset", parentID: nil)
    check(
        "Clearing the default icon gives the next folder the plain symbol",
        plain != nil && state.folders.first { $0.id == plain }?.arcIcon == nil)
    let encoded = try JSONEncoder().encode(state)
    let restored = try JSONDecoder().decode(BrowserState.self, from: encoded)
    check(
        "The switches survive a saved session",
        restored.loadsTaggedOnLaunch == true && restored.selectsTaggedOnHover == false
            && !restored.taggedTabsSwitchOnHover && restored.newFoldersStartCollapsed == true
            && restored.defaultFolderIcon == nil)
    var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any]
    object?.removeValue(forKey: "loadsTaggedOnLaunch")
    object?.removeValue(forKey: "selectsTaggedOnHover")
    object?.removeValue(forKey: "newFoldersStartCollapsed")
    object?.removeValue(forKey: "defaultFolderIcon")
    let older = try JSONDecoder().decode(
        BrowserState.self, from: JSONSerialization.data(withJSONObject: object ?? [:]))
    check(
        "A session saved before the switches existed still loads marked pages and opens new folders",
        older.loadsTaggedOnLaunch == nil && older.taggedPagesLoadOnLaunch
            && older.selectsTaggedOnHover == nil && older.taggedTabsSwitchOnHover
            && older.taggedPagesToLoad().contains { $0.id == marked }
            && !older.newFolderStartsCollapsed && older.defaultFolderIcon == nil)
    check("The switches keep the session valid", valid(state))
}

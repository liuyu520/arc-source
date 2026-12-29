import ArcReplicaCore
import Foundation

func runArcFollowChecks() throws {
    var base = BrowserState.fresh()
    let a = base.open(URL(string: "https://one.example.test")!, title: "One")
    base.setLocation(a, .pinned)
    let b = base.open(URL(string: "https://two.example.test")!, title: "Two")
    base.setLocation(b, .pinned)
    base.arcFollow = try ArcConfigurationFollow.start(base)
    var local = base
    var remote = base
    local.renameTab(a, title: "Local One")
    remote.renameTab(b, title: "Arc Two")
    let independent = try ArcConfigurationFollow.merge(local: local, incoming: remote)
    check(
        "Arc follow merges independent changes",
        independent.conflicts.isEmpty && independent.state.tab(a)?.title == "Local One"
            && independent.state.tab(b)?.title == "Arc Two")
    check("Arc follow retains local history", independent.state.history == local.history)
    var otherWindow = base
    otherWindow.select(a)
    otherWindow.switchSpace(base.spaces[1].id)
    otherWindow.spaces.reverse()
    let switched = try ArcConfigurationFollow.merge(local: base, incoming: otherWindow)
    check(
        "Following Arc's Space reorder keeps the local Space and tab selection",
        switched.conflicts.isEmpty && switched.state.spaces == otherWindow.spaces
            && switched.state.currentSpaceID == base.currentSpaceID
            && switched.state.selectedTabs == base.selectedTabs)
    var splitWindow = base
    splitWindow.split(with: a)
    let split = try ArcConfigurationFollow.merge(local: local, incoming: splitWindow)
    check(
        "Opening a split in Arc keeps the replica's single pane",
        split.conflicts.isEmpty && split.state.secondaryTabID == nil
            && split.state.selectedTab?.id == b)
    var browsing = base
    browsing.navigate(a, to: "https://one.example.test/login", now: Date(), recordHistory: false)
    let navigated = try ArcConfigurationFollow.merge(local: browsing, incoming: remote)
    check(
        "Arc follow ignores transient pinned navigation",
        navigated.conflicts.isEmpty && navigated.state.tab(a)?.url == "https://one.example.test/login"
            && navigated.state.tab(a)?.pinnedURL == base.tab(a)?.pinnedURL)
    var tagged = base
    tagged.toggleTag(for: b)
    let followed = try ArcConfigurationFollow.merge(local: tagged, incoming: remote)
    let reimported = try ArcConfigurationPolicy.prepareImport(remote, preserving: tagged)
    check(
        "Following or reimporting Arc preserves the Tag on the renamed tab",
        followed.conflicts.isEmpty && followed.state.tab(b)?.isTagged == true
            && followed.state.tab(b)?.title == "Arc Two" && reimported.tab(b)?.isTagged == true)
    var reassigned = remote
    let otherProfile = reassigned.addProfile(name: "Other")
    let otherSpace = reassigned.addSpace(title: "Other", profileID: otherProfile)
    reassigned.move(b, to: otherSpace)
    let other = try ArcConfigurationPolicy.prepareImport(reassigned, preserving: tagged)
    check(
        "A fresh import of a tab into a different Profile does not inherit its old Tag",
        other.tab(b)?.isTagged == false)
    remote.renameTab(a, title: "Arc One")
    remote.switchSpace(base.spaces[1].id)
    let conflict = try ArcConfigurationFollow.merge(local: local, incoming: remote)
    check(
        "Arc follow detects same-field conflicts",
        !conflict.conflicts.isEmpty && conflict.state.tab(a)?.title == "Local One")
    check(
        "Arc follow retains independent remote changes during conflict",
        conflict.state.tab(b)?.title == "Arc Two")
    let chooseRemote = try ArcConfigurationFollow.resolve(conflict.state, using: .useArc)
    check(
        "Arc follow explicit remote conflict resolution",
        chooseRemote.conflicts.isEmpty && chooseRemote.state.tab(a)?.title == "Arc One"
            && chooseRemote.state.arcFollow?.pendingIncoming == nil
            && chooseRemote.state.currentSpaceID == local.currentSpaceID
            && chooseRemote.state.selectedTabs == local.selectedTabs)
    var editedWhilePending = conflict.state
    editedWhilePending.renameTab(b, title: base.tab(b)!.title)
    let scoped = try ArcConfigurationFollow.resolve(editedWhilePending, using: .useArc)
    check(
        "Accepting a pending title conflict preserves a later edit to another title",
        scoped.state.tab(a)?.title == "Arc One" && scoped.state.tab(b)?.title == base.tab(b)?.title)
    let chooseLocal = try ArcConfigurationFollow.resolve(conflict.state, using: .keepReplica)
    check(
        "Arc follow explicit local conflict resolution",
        chooseLocal.conflicts.isEmpty && chooseLocal.state.tab(a)?.title == "Local One"
            && chooseLocal.state.tab(b)?.title == "Arc Two")
    var deleted = base
    deleted.remove(a)
    let deletion = try ArcConfigurationFollow.merge(local: local, incoming: deleted)
    check(
        "Arc follow edit-delete conflict keeps local data",
        !deletion.conflicts.isEmpty && deletion.state.tab(a) != nil)
    let acceptedDeletion = try ArcConfigurationFollow.resolve(deletion.state, using: .useArc)
    check(
        "Arc follow deletion repairs window selection",
        acceptedDeletion.state.tab(a) == nil && valid(acceptedDeletion.state))
    var left = base
    var right = base
    left.addSpace(title: "Local new")
    right.addSpace(title: "Arc new")
    let insertion = try ArcConfigurationFollow.merge(local: left, incoming: right)
    check(
        "Arc follow merges concurrent Space insertions",
        insertion.conflicts.isEmpty && insertion.state.spaces.count == base.spaces.count + 2)
    check(
        "Arc follow merged Space order contains each ID once",
        Set(insertion.state.spaces.map(\.id)).count == insertion.state.spaces.count)
    let folder = TabFolder(spaceID: base.currentSpaceID, title: "Folder")
    var nested = base
    nested.folders.append(folder)
    nested.move(a, to: nested.currentSpaceID, folderID: folder.id)
    nested.arcFollow = try ArcConfigurationFollow.start(nested)
    var localNested = nested
    var remoteNested = nested
    let added = localNested.open(URL(string: "https://new.example.test")!)
    localNested.move(added, to: localNested.currentSpaceID, folderID: folder.id)
    remoteNested.deleteFolder(folder.id)
    var live = nested
    live.liveFolderRules = [LiveFolderRule(folderID: folder.id, hostSuffix: "fixture.test")]
    let removedLive = try ArcConfigurationFollow.merge(local: live, incoming: remoteNested)
    check(
        "Following a deleted folder retires its local rule without blocking the import",
        removedLive.conflicts.isEmpty && removedLive.state.liveFolderRules?.isEmpty == true
            && !removedLive.state.folders.contains { $0.id == folder.id } && valid(removedLive.state))
    let graphConflict = try ArcConfigurationFollow.merge(local: localNested, incoming: remoteNested)
    check(
        "Arc follow blocks dangling folder merges",
        !graphConflict.conflicts.isEmpty && graphConflict.state.tab(added) != nil
            && valid(graphConflict.state))
    let resolvedGraph = try ArcConfigurationFollow.resolve(graphConflict.state, using: .keepReplica)
    check(
        "Arc follow keeps local tree after dependency resolution",
        resolvedGraph.conflicts.isEmpty && resolvedGraph.state.tab(added)?.folderID == folder.id
            && valid(resolvedGraph.state))
    var reviewingGraph = graphConflict.state
    reviewingGraph.renameTab(b, title: "Unrelated draft")
    let arcGraph = try ArcConfigurationFollow.resolve(reviewingGraph, using: .useArc)
    check(
        "Accepting a deleted folder reparents its local tab and keeps unrelated edits",
        arcGraph.conflicts.isEmpty && !arcGraph.state.folders.contains { $0.id == folder.id }
            && arcGraph.state.tab(added) != nil && arcGraph.state.tab(added)?.folderID == folder.parentID
            && arcGraph.state.tab(b)?.title == "Unrelated draft" && valid(arcGraph.state))
    let encoder = JSONEncoder()
    let saved = try encoder.encode(conflict.state)
    let restored = try JSONDecoder().decode(BrowserState.self, from: saved)
    check("Arc follow pending conflicts survive restart", restored.arcFollow == conflict.state.arcFollow)
    let newSource = try ArcConfigurationFollow.merge(local: chooseLocal.state, incoming: remote)
    check("Arc follow advanced baseline avoids repeated conflict", newSource.conflicts.isEmpty)
    var touched = base
    let newer = Date().addingTimeInterval(1000)
    touched.tabs[0].lastUsedAt = newer
    let activity = try ArcConfigurationFollow.merge(local: base, incoming: touched)
    check(
        "Arc follow keeps newer native activity timestamps",
        activity.state.tab(touched.tabs[0].id)?.lastUsedAt == newer)
    var chrome = base
    let section = TabFolder(spaceID: chrome.currentSpaceID, title: "Section")
    chrome.folders.append(section)
    chrome.sidebarVisible = true
    chrome.sidebarWidth = 240
    if let index = chrome.spaces.firstIndex(where: { $0.id == chrome.currentSpaceID }) {
        chrome.spaces[index].pinnedSectionCollapsed = false
    }
    chrome.arcFollow = try ArcConfigurationFollow.start(chrome)
    var arcChrome = chrome
    arcChrome.sidebarVisible = false
    arcChrome.sidebarWidth = 120
    if let index = arcChrome.spaces.firstIndex(where: { $0.id == arcChrome.currentSpaceID }) {
        arcChrome.spaces[index].pinnedSectionCollapsed = true
    }
    if let index = arcChrome.folders.firstIndex(where: { $0.id == section.id }) {
        arcChrome.folders[index].collapsed = true
    }
    let keptChrome = try ArcConfigurationFollow.merge(local: chrome, incoming: arcChrome)
    check(
        "Arc follow does not close a sidebar that still matches the baseline",
        keptChrome.state.sidebarVisible && keptChrome.state.sidebarWidth == 240
            && keptChrome.state.currentSpace.pinnedSectionCollapsed != true
            && keptChrome.state.folders.first { $0.id == section.id }?.collapsed == false
            && !keptChrome.conflicts.contains { $0.path == "sidebarVisible" || $0.path == "sidebarWidth" })
    let acceptArcChrome = try ArcConfigurationFollow.merge(
        local: chrome, incoming: arcChrome, resolution: .useArc)
    check(
        "Explicit Arc conflict resolution preserves all local sidebar settings",
        acceptArcChrome.state.sidebarVisible && acceptArcChrome.state.sidebarWidth == 240
            && acceptArcChrome.state.currentSpace.pinnedSectionCollapsed != true
            && acceptArcChrome.state.folders.first { $0.id == section.id }?.collapsed == false)
    let independentMode = ArcConfigurationPolicy.migrate(base)
    check(
        "Arc configuration defaults to independent copy",
        independentMode.effectiveArcConfigurationMode == .independent
            && independentMode.arcFollow?.enabled == false)
    check(
        "Independent-mode migration preserves workspace data",
        independentMode.tabs == base.tabs && independentMode.spaces == base.spaces
            && independentMode.arcFollow?.baseline == base.arcFollow?.baseline)
    let explicitFollow = try ArcConfigurationPolicy.select(.followArc, in: independentMode)
    check(
        "Following requires an explicit saved choice",
        ArcConfigurationPolicy.migrate(explicitFollow).arcFollow?.enabled == true
            && explicitFollow.arcConfigurationMode == .followArc)
    let independentImport = try ArcConfigurationPolicy.prepareImport(base)
    check(
        "Manual import does not re-enable following",
        independentImport.effectiveArcConfigurationMode == .independent
            && independentImport.arcFollow?.enabled == false)
    let encodedPolicy = try JSONEncoder().encode(independentMode)
    let savedPolicy = try JSONDecoder().decode(BrowserState.self, from: encodedPolicy)
    check(
        "Independent configuration choice survives restart",
        savedPolicy.arcConfigurationMode == .independent && savedPolicy.arcFollow?.enabled == false)
}

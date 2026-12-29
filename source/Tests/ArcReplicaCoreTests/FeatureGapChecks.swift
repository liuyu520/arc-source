import ArcReplicaCore
import Foundation

func runFeatureGapChecks() throws {
    var state = BrowserState.fresh()
    let home = state.currentSpaceID
    let profile = state.currentSpace.profileID
    let other = state.addProfile(name: "Other")
    let otherSpace = state.addSpace(title: "Other", profileID: other)
    state.switchSpace(home)
    let tab = state.open(URL(string: "https://news.example.test/story")!)
    state.navigate(tab, to: "https://news.example.test/story", title: "Story | Example")
    state.navigate(tab, to: "https://other.example.test/private", title: "Secret")
    state.switchSpace(otherSpace)
    let otherTab = state.open(URL(string: "https://other.example.test/")!)
    state.navigate(otherTab, to: "https://other.example.test/keep", title: "Keep")
    state.switchSpace(home)
    let cutoff = state.history.first { $0.profileID == profile }!.visitedAt.addingTimeInterval(-1)
    state.clearHistory(profileID: profile, since: cutoff)
    check(
        "Clearing history stays inside one Profile",
        state.history.allSatisfy { $0.profileID != profile }
            && state.history.contains { $0.profileID == other })

    state.profiles[0].siteSearches = [
        SiteSearch(keyword: "ex", title: "Example", urlTemplate: "https://example.test/search?q={searchTerms}")
    ]
    state.profiles[0].searchURLTemplate = SearchTemplate.duckDuckGo
    check(
        "A site-search keyword beats the Profile template",
        state.searchURL("ex swift", profileID: profile)?.host == "example.test")
    check(
        "Another Profile does not see that keyword",
        state.searchURL("ex swift", profileID: other)?.host == "www.google.com")
    check(
        "An empty keyword still uses the Profile template",
        state.searchURL("plain words", profileID: profile)?.host == "duckduckgo.com")
    check(
        "No template still falls back to Google",
        BrowserState.fresh().searchURL("plain words")?.host == "www.google.com")

    let theme = SpaceThemeColor.applying(hex: "DBD4EF", to: .object(["window": .string("kept")]))
    let color = theme?["background"]["single"]["_0"]["style"]["color"]["_0"]["blendedSingleColor"]["_0"]["color"]
    check(
        "Theme edits write the background path the window already reads",
        theme?["window"].string == "kept" && color?["red"].double.map { abs($0 - 219.0 / 255) < 0.001 } == true)

    state.setShortcutOverride(action: "reload", key: "r", modifierMask: NSEventMaskCommand)
    check(
        "Shortcut overrides use the userOverrides shape",
        state.replicaKeyBindings?["userOverrides"].array.first?["action"]["identifier"].string == "reload"
            && state.replicaKeyBindings?["userOverrides"].array.first?["state"]["keyEquivalent"].string == "r")
    state.setShortcutOverride(action: "reload", key: "", modifierMask: nil)
    check(
        "Clearing a shortcut marks the override unset",
        state.replicaKeyBindings?["userOverrides"].array.first?["state"].object.keys.contains("unset") == true)

    check(
        "Tidy drops a host suffix and leaves custom titles alone",
        TidyTabTitles.tidy(title: "Story | Example", url: "https://news.example.test/story") == "Story"
            && TidyTabTitles.tidy(title: "Keep - Unrelated", url: "https://news.example.test/") == "Keep - Unrelated")
    let today = state.tabs.first { $0.id == tab }!
    state.tabs[state.tabs.firstIndex { $0.id == tab }!].title = "Story | Example"
    state.tabs[state.tabs.firstIndex { $0.id == tab }!].location = .today
    state.tabs[state.tabs.firstIndex { $0.id == tab }!].customTitle = nil
    _ = today
    check("Tidy command only rewrites unpinned titles in the current Space", state.tidyUnpinnedTitles() == 1)

    let folder = TabFolder(spaceID: state.currentSpaceID, title: "Live")
    state.folders.append(folder)
    state.history.insert(
        HistoryEntry(
            profileID: profile, url: "https://docs.example.test/a", title: "Docs", visitedAt: Date()),
        at: 0)
    state.liveFolderRules = [LiveFolderRule(folderID: folder.id, hostSuffix: "example.test", limit: 8)]
    check(
        "A live folder adds matching history without removing tabs",
        state.refreshLiveFolder(state.liveFolderRules![0].id) >= 1
            && state.tabs.contains { $0.folderID == folder.id }
            && state.tabs.contains { $0.id == otherTab })

    let chrome = Data(
        #"{"roots":{"bookmark_bar":{"children":[{"type":"url","name":"Docs","url":"https://docs.example.test/a"},{"type":"url","name":"Bad","url":"javascript:alert(1)"}]}}}"#
            .utf8)
    let imported = BookmarkFile.parse(chrome)
    check(
        "Bookmark import keeps http links and drops javascript",
        imported.count == 1 && imported[0].url.hasPrefix("https://"))
    let html = Data(#"<a href="https://html.example.test/">HTML</a>"#.utf8)
    check("Netscape bookmarks are read too", BookmarkFile.parse(html).count == 1)
    check(
        "Directions need two plain places",
        InstantLink.directions(in: "从 家 到 公司")?.to == "公司"
            && InstantLink.directions(in: "https://a.test to https://b.test") == nil)
    check(
        "Flights and images stay separate from directions",
        InstantLink.flights(in: "航班 从 上海 到 东京")?.to == "东京"
            && InstantLink.directions(in: "航班 从 上海 到 东京") == nil
            && InstantLink.imageQuery(in: "图片 山") == "山"
            && InstantLink.imageURL("山")?.query?.contains("tbm=isch") == true)

    let history = [
        HistoryEntry(profileID: profile, url: "https://docs.example.test/a", title: "Docs", visitedAt: Date()),
        HistoryEntry(profileID: other, url: "https://secret.example.test/", title: "Docs", visitedAt: Date()),
    ]
    let candidates = PaletteHistory.candidates(
        entries: history, profileID: profile, query: "docs", excluding: ["https://docs.example.test/a"])
    check("Palette history excludes open tabs and other Profiles", candidates.isEmpty)
    let repeated = history[0]
    let far = HistoryEntry(
        profileID: profile, url: "https://more.example.test/", title: "Docs", visitedAt: Date())
    let index = HistorySearchIndex(Array(repeating: repeated, count: 45) + history + [far, far])
    check(
        "Palette history fills the limit after excluding duplicates and open URLs",
        index.search(profileID: profile, query: "DOCS", limit: 4, excluding: [repeated.url]) == [far]
            && index.search(profileID: profile, query: "docs", limit: 3).count == 3)

    state.notes = [LocalNote(profileID: profile, title: "本地")]
    state.profiles[0].blocksAdsAndTrackers = true
    let encoded = try JSONEncoder().encode(state)
    var object = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
    object.removeValue(forKey: "replicaKeyBindings")
    object.removeValue(forKey: "liveFolderRules")
    object.removeValue(forKey: "notes")
    object.removeValue(forKey: "trayFiles")
    var profiles = object["profiles"] as! [[String: Any]]
    profiles[0].removeValue(forKey: "blocksAdsAndTrackers")
    profiles[0].removeValue(forKey: "siteSearches")
    object["profiles"] = profiles
    var boosts = object["boosts"] as! [[String: Any]]
    if !boosts.isEmpty { boosts[0].removeValue(forKey: "javascript") }
    object["boosts"] = boosts
    let stripped = try JSONSerialization.data(withJSONObject: object)
    let decoded = try JSONDecoder().decode(BrowserState.self, from: stripped)
    check(
        "Older sessions still decode without the new fields",
        decoded.notes == nil && decoded.profiles[0].blocksAdsAndTrackers == nil
            && decoded.profiles[0].siteSearches == nil && decoded.replicaKeyBindings == nil)
    check("Migrated session stays valid", valid(state))

    var volume = BrowserState.fresh()
    let volumeTab = volume.open(URL(string: "https://audio.example.test/")!)
    volume.setMediaVolume(0.25, for: volumeTab)
    check("A chosen tab volume is stored below full", volume.tab(volumeTab)?.mediaVolume == 0.25)
    volume.setMediaVolume(1, for: volumeTab)
    check("Full volume is stored as nil", volume.tab(volumeTab)?.mediaVolume == nil && volume.tab(volumeTab)?.playbackVolume == 1)
    check(
        "Page answers come only from matching sentences",
        PageAnswer.answer(question: "发票", pageText: "本页详细说明发票抬头应当如何填写。\n下一句只讲明天的天气。")
            .contains("发票抬头")
            && PageAnswer.answer(question: "火星基地", pageText: "本页说明发票抬头。")
                == "这一页里没有和问题对应的句子。")
    volume.canvases = [
        LocalCanvas(
            profileID: volume.currentSpace.profileID, title: "草图",
            strokes: [CanvasStroke(xs: [0, 1], ys: [0, 1])])
    ]
    check("A local canvas stays inside the session", valid(volume))

    let points = (0...200).map { step in CGPoint(x: CGFloat(step), y: CGFloat(200 - step)) }
    let stroke = CanvasStroke(sampling: points, in: CGSize(width: 200, height: 200))
    volume.canvases?[0].strokes = Array(repeating: stroke, count: LocalCanvas.strokeLimit)
    check(
        "A full canvas of long drags preserves endpoints and saves",
        stroke.xs.count == CanvasStroke.pointLimit && stroke.xs.first == 0 && stroke.xs.last == 1
            && stroke.ys.first == 1 && stroke.ys.last == 0 && valid(volume))
    volume.canvases?[0].strokes.append(stroke)
    check("Canvas validation uses the same editor limit", !valid(volume))

    let sibling = TabFolder(spaceID: otherSpace, title: "Other")
    let child = TabFolder(spaceID: home, title: "Child")
    state.folders += [sibling, child]
    state.folders[state.folders.count - 1].parentID = folder.id
    state.liveFolderRules?.append(LiveFolderRule(folderID: sibling.id, hostSuffix: "other.test"))
    let attached = state.tabs.filter { $0.folderID == folder.id }.map(\.id)
    var deleted = state
    deleted.deleteFolder(folder.id)
    check(
        "Deleting a live folder keeps its contents and unrelated rules",
        valid(deleted) && deleted.liveFolderRules?.map(\.folderID) == [sibling.id]
            && attached.allSatisfy { deleted.tab($0) != nil && deleted.tab($0)?.folderID == nil }
            && deleted.folders.contains { $0.id == child.id && $0.parentID == nil })
    deleted = state
    deleted.deleteSpace(home)
    check(
        "Deleting a Space removes only its live-folder rules",
        valid(deleted) && deleted.liveFolderRules?.map(\.folderID) == [sibling.id])

    var incoming = state
    incoming.notes = nil
    incoming.replicaKeyBindings = nil
    incoming.liveFolderRules = nil
    incoming.profiles[0].blocksAdsAndTrackers = nil
    incoming.profiles[0].siteSearches = nil
    incoming.deleteFolder(sibling.id)
    let writer = state.addProfile(name: "Local documents")
    _ = state.addSpace(title: "Drafts", profileID: writer)
    state.notes = [LocalNote(profileID: writer, title: "Draft", body: "保留正文")]
    state.canvases = [LocalCanvas(profileID: writer, title: "Sketch", strokes: [stroke])]
    state.trayFiles = [TrayFile(title: "Capture", filename: "capture.png")]
    state.setMediaVolume(0.25, for: tab)
    state.setMuted(true, for: tab)
    state.cloudSync = CloudSyncBookmark(enabled: true, revision: 12)
    let merged = try ArcConfigurationPolicy.prepareImport(incoming, preserving: state)
    let restored = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(merged))
    check(
        "A changed reimport advances the existing sync bookmark once",
        restored.cloudSync?.deviceID == state.cloudSync?.deviceID && restored.cloudSync?.revision == 13)
    check(
        "Import keeps authored documents, tray references and a reachable owner Profile",
        valid(restored) && restored.notes == state.notes && restored.canvases == state.canvases
            && restored.trayFiles == state.trayFiles && restored.preferredSpaceID(for: writer) != nil)
    check(
        "Import keeps scoped preferences, shortcuts and only live hosts",
        restored.profiles[0].blocksAdsAndTrackers == true
            && restored.profiles[0].siteSearches == state.profiles[0].siteSearches
            && restored.replicaKeyBindings == state.replicaKeyBindings
            && restored.tab(tab)?.isMuted == true && restored.tab(tab)?.playbackVolume == 0.25
            && restored.liveFolderRules?.map(\.folderID) == [folder.id])
}

private let NSEventMaskCommand: UInt = 1 << 20

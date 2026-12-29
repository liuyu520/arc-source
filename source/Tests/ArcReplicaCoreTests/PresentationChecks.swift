import ArcReplicaCore
import Foundation

func checkPageActivityPolicy() throws {
    let watching = PageActivityPolicy(
        presented: true, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false)
    check(
        "The page the user is looking at keeps rendering",
        !watching.holdsRendering && !watching.hidesWebView)
    let behind = PageActivityPolicy(
        presented: true, applicationActive: false, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .recent)
    check(
        "Another foreground app leaves a page active for fifteen minutes",
        !behind.holdsRendering && !behind.hidesWebView)
    let behindResting = PageActivityPolicy(
        presented: true, applicationActive: false, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .resting)
    check(
        "After fifteen minutes another foreground app suspends without blanking the window",
        behindResting.holdsRendering && !behindResting.hidesWebView)
    let covered = PageActivityPolicy(
        presented: true, applicationActive: true, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .recent)
    check(
        "A covered or miniaturized window stays active for fifteen minutes",
        !covered.holdsRendering && !covered.hidesWebView)
    let coveredResting = PageActivityPolicy(
        presented: true, applicationActive: true, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .resting)
    check(
        "A covered window suspends after fifteen minutes without being hidden",
        coveredResting.holdsRendering && !coveredResting.hidesWebView)
    let music = PageActivityPolicy(
        presented: true, applicationActive: false, windowOnScreen: false, playingAudio: true,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false)
    check(
        "Audible playback stays live while the app is in the background",
        !music.holdsRendering && !music.hidesWebView)
    let parked = PageActivityPolicy(
        presented: false, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false)
    check(
        "A parked page with no recent visit is hidden and not suspended again",
        parked.hidesWebView && !parked.holdsRendering)
    let kept = PageActivityPolicy(
        presented: false, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .recent)
    check(
        "A page left within fifteen minutes stays active, including after leaving the app",
        !kept.hidesWebView && !kept.holdsRendering)
    let away = PageActivityPolicy(
        presented: true, applicationActive: false, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .recent)
    check(
        "The front page stays active for fifteen minutes after the app leaves the foreground",
        !away.hidesWebView && !away.holdsRendering)
    let resting = PageActivityPolicy(
        presented: false, applicationActive: false, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .resting)
    check(
        "After fifteen minutes the page is suspended in place and not yet hidden",
        !resting.hidesWebView && resting.holdsRendering)
    let stale = PageActivityPolicy(
        presented: false, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .expired)
    check(
        "A page left for more than an hour is hidden so WebKit may kill it",
        stale.hidesWebView && !stale.holdsRendering)
    let lookedAt = PageActivityPolicy(
        presented: true, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        visitAge: .expired)
    check(
        "The page being looked at stays active even if its stored visit is old",
        !lookedAt.hidesWebView && !lookedAt.holdsRendering)
    let visited = Date(timeIntervalSince1970: 1_800_000_000)
    check(
        "Fifteen minutes is still active, one second later rests, and an hour plus one second expires",
        PageActivityPolicy.visitAge(
            lastUsedAt: visited, now: visited.addingTimeInterval(PageActivityPolicy.liveInterval))
            == .recent
            && PageActivityPolicy.visitAge(
                lastUsedAt: visited,
                now: visited.addingTimeInterval(PageActivityPolicy.liveInterval + 1)) == .resting
            && PageActivityPolicy.visitAge(
                lastUsedAt: visited,
                now: visited.addingTimeInterval(PageActivityPolicy.inactiveInterval)) == .resting
            && PageActivityPolicy.visitAge(
                lastUsedAt: visited,
                now: visited.addingTimeInterval(PageActivityPolicy.inactiveInterval + 1)) == .expired
            && PageActivityPolicy.liveInterval == 15 * 60
            && PageActivityPolicy.inactiveInterval == 60 * 60)
    let calmRecent = PageActivityPolicy.budget(rank: 0, strain: .calm)
    let calmCold = PageActivityPolicy.budget(rank: 3, strain: .calm)
    let tight = PageActivityPolicy.budget(rank: 0, strain: .strained)
    let criticalCold = PageActivityPolicy.budget(rank: 2, strain: .critical)
    check(
        "The page just left keeps fifteen minutes; a colder page rests sooner; pressure shortens both",
        calmRecent.live == 15 * 60 && calmRecent.inactive == 60 * 60
            && calmCold.live == 2 * 60 && calmCold.inactive == 15 * 60
            && tight.live == 15 * 60 / 2 && tight.inactive == 30 * 60
            && criticalCold.live == 0 && criticalCold.inactive == 60
            && PageActivityPolicy.visitAge(
                lastUsedAt: visited, now: visited.addingTimeInterval(3 * 60),
                budget: calmCold) == .resting
            && PageActivityPolicy.visitAge(
                lastUsedAt: visited, now: visited.addingTimeInterval(1),
                budget: criticalCold) == .resting)
    let opening = PageActivityPolicy(
        presented: false, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        currentPane: true)
    check(
        "The pane being opened stays active before its host view is mounted",
        !opening.hidesWebView && !opening.holdsRendering)
    let starting = PageActivityPolicy(
        presented: false, applicationActive: true, windowOnScreen: true, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: true)
    check(
        "A parked load stays eligible until WebKit accepts the navigation",
        !starting.hidesWebView && !starting.holdsRendering)
    let capture = PageActivityPolicy(
        presented: false, applicationActive: false, windowOnScreen: false, playingAudio: false,
        capturingMedia: true, pictureInPicture: false, awaitingNavigationStart: false)
    check(
        "Camera, microphone, or display capture is not frozen or hidden",
        !capture.holdsRendering && !capture.hidesWebView)
    let pip = PageActivityPolicy(
        presented: false, applicationActive: false, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: true, awaitingNavigationStart: false)
    check(
        "Picture in picture is not frozen or hidden",
        !pip.holdsRendering && !pip.hidesWebView)
    let stayed = PageActivityPolicy(
        presented: false, applicationActive: false, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        resident: true, visitAge: .expired)
    check(
        "A configured site is not suspended or hidden after its hide window",
        !stayed.holdsRendering && !stayed.hidesWebView)
    let stayedCritical = PageActivityPolicy(
        presented: false, applicationActive: false, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        resident: true, strain: .critical, visitAge: .expired)
    check(
        "Under critical strain a configured site suspends in place but is never hidden",
        stayedCritical.holdsRendering && !stayedCritical.hidesWebView)
    var busy = stayedCritical
    busy.playingAudio = true
    check("A critical-pressure resident page still plays media", !busy.holdsRendering)
    busy.playingAudio = false
    busy.currentPane = true
    busy.applicationActive = true
    busy.windowOnScreen = true
    check("The visible resident pane remains interactive under critical pressure", !busy.holdsRendering)
    let strains: [SystemStrain] = [.calm, .strained, .critical]
    check("Warm slots fall with pressure and disappear after idling",
        strains.map { PageActivityPolicy.warmLimit(strain: $0, idle: false) } == [10, 3, 0]
            && strains.allSatisfy { PageActivityPolicy.warmLimit(strain: $0, idle: true) == 0 })
    let timing = PageActivityPolicy.Timing(liveInterval: 5 * 60, inactiveInterval: 20 * 60)
    var customized = BrowserState.fresh()
    customized.pageActivityTiming = timing
    let back = customized.open(URL(string: "https://timing.example.test")!, now: visited)
    let front = customized.open(URL(string: "about:blank")!, now: visited)
    let visits = PageVisitIndex(tabs: customized.tabs, foreground: customized.presentedTabIDs)
    let boundary = visited.addingTimeInterval(timing.inactiveInterval)
    check("Eviction honors the same custom boundary and grace as rendering",
        customized.retainedTabIDs(from: customized.tabs, warmLimit: 0, now: boundary, visits: visits) == [front, back]
            && customized.retainedTabIDs(from: customized.tabs, warmLimit: 0,
                now: boundary.addingTimeInterval(1), visits: visits) == [front]
            && PageActivityPolicy.timeUntilNextStage(since: visited, now: boundary,
                budget: visits.budget(for: back, strain: .calm, timing: timing)) == timing.boundaryGrace)
    check(
        "A timing override resizes the visit windows",
        PageActivityPolicy.budget(rank: 0, strain: .calm, timing: timing)
            == VisitBudget(live: 5 * 60, inactive: 20 * 60)
            && PageActivityPolicy.visitAge(
                lastUsedAt: Date(timeIntervalSinceNow: -10 * 60),
                now: Date(), budget: PageActivityPolicy.budget(rank: 0, strain: .calm, timing: timing))
                == .resting)
}

func checkResidentWebsites() throws {
    var state = BrowserState.fresh()
    check("An empty configuration keeps nothing", !state.keepsResident("https://stay.example.test/"))
    check(
        "A bare host is stored as https and does not pull in another host",
        state.addResidentWebsite("Stay.Example.TEST.")
            && state.residentWebsites?.count == 1
            && state.keepsResident("https://user@stay.example.test:8443/path?q=1#h")
            && state.keepsResident("HTTPS://stay.example.test./")
            && !state.keepsResident("http://stay.example.test/")
            && !state.keepsResident("https://www.stay.example.test/")
            && !state.keepsResident("https://stay.example.test.evil.test/")
            && !state.keepsResident("https://evil.example.test/stay.example.test")
            && !state.keepsResident("https://stay.example.test@evil.example.test/"))
    check(
        "The same origin is not stored twice",
        state.addResidentWebsite("https://stay.example.test/other") && state.residentWebsites?.count == 1)
    check(
        "http is a separate address",
        state.addResidentWebsite("http://stay.example.test/only")
            && state.keepsResident("http://STAY.example.test/x")
            && state.residentWebsites?.count == 2)
    check(
        "A bad address is refused",
        !state.addResidentWebsite(" ") && !state.addResidentWebsite("ftp://stay.example.test/")
            && !state.addResidentWebsite("https://") && state.residentWebsites?.count == 2)
    try state.validate()
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let cold = state.open(
        URL(string: "https://other.example.test/old")!, now: now.addingTimeInterval(-10_000))
    let kept = state.open(
        URL(string: "https://stay.example.test/page")!, now: now.addingTimeInterval(-10_000))
    let front = state.open(URL(string: "https://front.example.test/")!, now: now)
    if let index = state.tabs.firstIndex(where: { $0.id == kept }) { state.tabs[index].suspended = true }
    let settled = now.addingTimeInterval(PageActivityPolicy.inactiveInterval + 1)
    let ids = Set([cold, kept, front])
    let retained = state.retainedTabIDs(among: ids, warmLimit: 0, now: settled, strain: .critical)
    check(
        "Critical pressure still keeps a configured site and the visible page",
        retained.contains(kept) && retained.contains(front) && !retained.contains(cold))
    let httpsID = state.residentWebsites?.first {
        $0.scheme == "https" && $0.host == "stay.example.test"
    }?.id
    if let httpsID { state.removeResidentWebsite(httpsID) }
    let released = state.retainedTabIDs(among: ids, warmLimit: 0, now: settled, strain: .critical)
    check(
        "Removing the address lets that page leave, and http does not keep the https tab",
        !released.contains(kept) && released.contains(front) && !released.contains(cold)
            && !state.keepsResident("https://stay.example.test/page")
            && state.keepsResident("http://stay.example.test/"))
    let data = try JSONEncoder().encode(state)
    let decoded = try JSONDecoder().decode(BrowserState.self, from: data)
    check("The list round-trips", decoded.residentWebsites == state.residentWebsites)
    var object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    object.removeValue(forKey: "residentWebsites")
    let legacyData = try JSONSerialization.data(withJSONObject: object)
    let legacy = try JSONDecoder().decode(BrowserState.self, from: legacyData)
    check(
        "A session saved before the list still opens",
        legacy.residentWebsites == nil && !legacy.keepsResident("http://stay.example.test/"))
    var local = BrowserState.fresh()
    check("Import keeps a configured address", local.addResidentWebsite("https://keep.example.test/a"))
    let imported = try ArcConfigurationPolicy.prepareImport(BrowserState.fresh(), preserving: local)
    check(
        "Re-importing Arc does not drop or widen the local list",
        imported.keepsResident("https://user@keep.example.test:9/b")
            && !imported.keepsResident("http://keep.example.test/")
            && !imported.keepsResident("https://www.keep.example.test/"))
}

func checkResidentWebsitePrefixes() throws {
    var state = BrowserState.fresh()
    check(
        "A bare prefix is stored as https with its path",
        state.addResidentWebsitePrefix(" Stay.Example.TEST./App ")
            && state.residentWebsites?.count == 1
            && state.residentWebsites?.first?.fullAddress == "https://stay.example.test/App")
    check(
        "A prefix keeps the addresses of that host which begin with it, nothing else",
        state.keepsResident("https://stay.example.test/App")
            && state.keepsResident("HTTPS://STAY.example.test.:8443/App/1?q=1#h")
            && state.keepsResident("https://user@stay.example.test:8443/Apple")
            && !state.keepsResident("https://stay.example.test/app")
            && !state.keepsResident("https://stay.example.test/other")
            && !state.keepsResident("https://stay.example.test.evil.test/App")
            && !state.keepsResident("https://stay.example.test@evil.example.test/App")
            && !state.keepsResident("http://stay.example.test/App")
            && !state.keepsResident("https://www.stay.example.test/App"))
    check(
        "The same prefix is not stored twice, and the whole site is another entry",
        state.addResidentWebsitePrefix("stay.example.test/App")
            && state.residentWebsites?.count == 1
            && state.addResidentWebsite("https://stay.example.test/other")
            && state.residentWebsites?.count == 2
            && state.keepsResident("https://stay.example.test/other")
            && state.addResidentWebsitePrefix("https://stay.example.test/Other")
            && state.residentWebsites?.count == 3)
    check(
        "A prefix that ends at the host is the whole site",
        state.addResidentWebsitePrefix("https://stay.example.test/")
            && state.addResidentWebsitePrefix("stay.example.test")
            && state.residentWebsites?.count == 3)
    check(
        "A bad prefix is refused",
        !state.addResidentWebsitePrefix(" ") && !state.addResidentWebsitePrefix("ftp://stay.example.test/app")
            && !state.addResidentWebsitePrefix("https://") && !state.addResidentWebsitePrefix("https:///app")
            && state.residentWebsites?.count == 3)
    try state.validate()
    if var first = state.residentWebsites?.first {
        first.prefix = "App"
        state.residentWebsites?[0] = first
    }
    check("A prefix that was not stored the way it is written is refused", !valid(state))

    var kept = BrowserState.fresh()
    kept.addResidentWebsitePrefix("https://stay.example.test/App")
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let matching = kept.open(
        URL(string: "https://stay.example.test/App/1")!, now: now.addingTimeInterval(-10_000))
    let sibling = kept.open(
        URL(string: "https://stay.example.test/other")!, now: now.addingTimeInterval(-10_000))
    let front = kept.open(URL(string: "https://front.example.test/")!, now: now)
    for id in [matching, sibling] {
        if let index = kept.tabs.firstIndex(where: { $0.id == id }) { kept.tabs[index].suspended = true }
    }
    let settled = now.addingTimeInterval(PageActivityPolicy.inactiveInterval + 1)
    let ids = Set([matching, sibling, front])
    let retained = kept.retainedTabIDs(among: ids, warmLimit: 0, now: settled, strain: .critical)
    check(
        "Critical pressure keeps the page under the prefix and the visible page, not the page beside it",
        retained.contains(matching) && retained.contains(front) && !retained.contains(sibling))
    if let prefixID = kept.residentWebsites?.first?.id { kept.removeResidentWebsite(prefixID) }
    let released = kept.retainedTabIDs(among: ids, warmLimit: 0, now: settled, strain: .critical)
    check(
        "Removing the prefix lets that page leave too",
        !released.contains(matching) && released.contains(front) && !released.contains(sibling))

    kept.addResidentWebsitePrefix("https://stay.example.test/App")
    let data = try JSONEncoder().encode(kept)
    let decoded = try JSONDecoder().decode(BrowserState.self, from: data)
    check("A prefix round-trips", decoded.residentWebsites == kept.residentWebsites)
    let entry = try JSONDecoder().decode(
        ResidentWebsite.self,
        from: Data("{\"id\":\"\(UUID().uuidString)\",\"scheme\":\"https\",\"host\":\"stay.example.test\"}".utf8))
    check(
        "An entry saved before prefixes existed still keeps the whole site",
        entry.prefix == nil && entry.matches(URL(string: "https://stay.example.test/other")!))
    var local = BrowserState.fresh()
    local.addResidentWebsitePrefix("https://keep.example.test/app")
    let imported = try ArcConfigurationPolicy.prepareImport(BrowserState.fresh(), preserving: local)
    check(
        "Re-importing Arc keeps a local prefix as narrow as it was",
        imported.keepsResident("https://keep.example.test/app/1")
            && !imported.keepsResident("https://keep.example.test/other"))
}

private func checkKeepActiveTab() throws {
    var state = BrowserState.fresh()
    let url = URL(string: "https://keep.example.test/page")!
    let active = state.open(url)
    let sibling = state.open(url)
    let front = state.open(URL(string: "about:blank")!)
    let later = Date().addingTimeInterval(7 * 24 * 3600)
    state.loadsTaggedOnLaunch = false
    let imported = state
    state.toggleTag(for: active)
    state.toggleTag(for: sibling)
    state.toggleKeepActive(for: active)
    let retained = state.retainedTabIDs(from: state.tabs, warmLimit: 0, now: later, strain: .critical)
    check("Of two tagged tabs at the same URL, only Keep Active prevents eviction and Today auto-archive",
        retained == [active, front] && state.tabsDueForArchive(now: later).map(\.id) == [sibling])
    let saved = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    check("Keep Active restores in the background even when tagged startup loads are off",
        saved.pagesToPreload().map(\.id) == [active] && saved.selectedTab?.id == front)
    let importedAgain = try ArcConfigurationPolicy.prepareImport(imported, preserving: saved)
    check("An Arc reimport preserves Keep Active on the matching tab only",
        importedAgain.tab(active)?.isKeptActive == true && importedAgain.tab(sibling)?.isKeptActive == false)
    var policy = PageActivityPolicy(
        presented: false, applicationActive: false, windowOnScreen: false, playingAudio: false,
        capturingMedia: false, pictureInPicture: false, awaitingNavigationStart: false,
        resident: true, keepActive: true, strain: .critical, visitAge: .resting)
    check("Keep Active overrides critical-pressure suspension on a resident website", !policy.holdsRendering)
    policy.resident = false
    policy.visitAge = .expired
    check("An expired Keep Active tab stays visible to WebKit in the background", !policy.hidesWebView)
    state.toggleKeepActive(for: active)
    check("Turning off Keep Active restores normal eviction and archive eligibility even with a Tag",
        state.tab(active)?.isTagged == true
            && state.retainedTabIDs(from: state.tabs, warmLimit: 0, now: later) == [front]
            && state.tabsDueForArchive(now: later).contains { $0.id == active } && state.pagesToPreload().isEmpty)
    state.setLocation(active, .pinned)
    state.close(active)
    state.toggleKeepActive(for: active)
    check("Keep Active reopens a closed pin without taking focus",
        state.tab(active)?.suspended == false && state.selectedTab?.id == front)
    state.close(active)
    check("An explicitly closed pin stays closed on the next launch", state.pagesToPreload().isEmpty)
}

func checkVisitRank() {
    var state = BrowserState.fresh()
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let older = state.open(
        URL(string: "https://rank.example.test/older")!, now: now.addingTimeInterval(-120))
    let previous = state.open(
        URL(string: "https://rank.example.test/previous")!, now: now.addingTimeInterval(-10))
    let front = state.open(URL(string: "https://rank.example.test/front")!, now: now)
    let looking = state.presentedTabIDs
    check(
        "The tab just left keeps the full window, and the one beside it shares that window",
        state.unattendedRank(of: previous, foreground: looking) == 0
            && !looking.contains(previous) && looking.contains(front))
    check(
        "A tab left earlier waits behind the recent ones",
        state.unattendedRank(of: older, foreground: looking) >= 1)
    let away: Set<UUID> = []
    check(
        "Leaving the app keeps the front tab and the one just before it together",
        state.unattendedRank(of: front, foreground: away) == 0
            && state.unattendedRank(of: previous, foreground: away) == 0
            && state.unattendedRank(of: older, foreground: away) >= 1)
}

func runPresentationChecks() throws {
    try checkPageActivityPolicy()
    try checkKeepActiveTab()
    try checkResidentWebsites()
    try checkResidentWebsitePrefixes()
    checkVisitRank()
    try checkTabStyleRules()
    try checkWebsiteFillRules()
    try checkWebsiteCurlRequests()
    try checkWebsiteVariables()
    try checkWorkflowRules()
    var copies = BrowserState.fresh()
    let url = URL(string: "https://reuse.example.test/path?q=1#section")!
    let home = copies.currentSpaceID
    let old = Date(timeIntervalSince1970: 100)
    let recent = Date(timeIntervalSince1970: 200)
    let a = copies.open(url, now: old)
    let b = copies.open(url, now: recent)
    var marked = copies
    marked.toggleTag(for: a)
    let decoded = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(marked))
    check(
        "A sidebar Tag survives reload on just its tab, even with the same URL",
        decoded.tab(a)?.isTagged == true && decoded.tab(b)?.isTagged == false && decoded.selectedTab?.id == b)
    marked.setLocation(a, .pinned)
    marked.close(a)
    check(
        "Closing a pinned page keeps its sidebar Tag",
        marked.tab(a)?.isTagged == true && marked.tab(a)?.suspended == true)
    marked.setLocation(a, .today)
    marked.archiveTab(a, automatic: false)
    let restoredID = marked.archive.first.flatMap { marked.restore($0.id) }
    check(
        "Restoring a tagged tab from the archive keeps its mark",
        restoredID.flatMap(marked.tab)?.isTagged == true)
    if let restoredID {
        marked.toggleTag(for: restoredID)
        check(
            "Removing a Tag restores the untagged session representation",
            marked.tab(restoredID)?.tagged == nil)
    }
    var preload = BrowserState.fresh()
    let preloadHome = preload.currentSpaceID
    let pinnedID = preload.open(URL(string: "https://tagged.example.test/pinned")!)
    preload.setLocation(pinnedID, .pinned)
    preload.toggleTag(for: pinnedID)
    preload.close(pinnedID)
    let todayID = preload.open(URL(string: "https://tagged.example.test/today")!)
    preload.toggleTag(for: todayID)
    let blankID = preload.open(URL(string: "about:blank")!)
    preload.toggleTag(for: blankID)
    let plainID = preload.open(URL(string: "https://plain.example.test/open")!)
    let awayID = preload.addSpace(title: "Tagged elsewhere", profileID: preload.currentSpace.profileID)
    preload.switchSpace(awayID)
    let remoteID = preload.open(URL(string: "https://tagged.example.test/remote")!)
    preload.toggleTag(for: remoteID)
    let favoriteID = preload.open(URL(string: "https://tagged.example.test/favorite")!)
    preload.setLocation(favoriteID, .favorite)
    preload.toggleTag(for: favoriteID)
    preload.switchSpace(preloadHome)
    let preloadOrder = preload.pagesToPreload().map(\.id)
    let preloadKept = preload.retainedTabIDs(
        from: preload.tabs, warmLimit: 1,
        now: Date().addingTimeInterval(PageActivityPolicy.inactiveInterval + 1))
    check(
        "Tagged startup skips closed pins and loads local pages before other Spaces",
        preloadOrder == [todayID, favoriteID, remoteID] && !preloadOrder.contains(blankID)
            && !preloadOrder.contains(plainID) && preload.tab(pinnedID)?.suspended == true
            && preload.selectedTab?.id != remoteID && valid(preload))
    check(
        "Startup loading gives closed and expired tagged pages no exemption from eviction",
        preloadKept == [plainID])
    check(
        "A page visited within fifteen minutes stays cached when the warm budget is already zero",
        preload.retainedTabIDs(from: preload.tabs, warmLimit: 0).contains(blankID))
    preload.toggleKeepActive(for: remoteID)
    check("A tagged Keep Active page loads once ahead of local Tags",
        preload.pagesToPreload().map(\.id) == [remoteID, todayID, favoriteID])
    check(
        "Only http and https addresses count as tagged websites",
        BrowserTab.isWebsiteAddress("https://tagged.example.test/a")
            && BrowserTab.isWebsiteAddress("http://127.0.0.1:9/a")
            && !BrowserTab.isWebsiteAddress("about:blank")
            && !BrowserTab.isWebsiteAddress("javascript:void(0)")
            && !BrowserTab.isWebsiteAddress("arc://settings"))
    copies.select(a, now: old)
    check("A selected matching copy outranks a more recent copy", copies.matchingOpenTab(for: url)?.id == a)
    let away = copies.addSpace(title: "Elsewhere")
    check("Most recently used remote copy wins", copies.matchingOpenTab(for: url)?.id == b)
    var rankedCopies = copies
    var urls = TabURLIndex(copies.tabs)
    rankedCopies.select(a, now: recent.addingTimeInterval(1))
    rankedCopies.renameTab(a, title: "Updated duplicate")
    rankedCopies.switchSpace(away)
    check("Reusing URL buckets reads the latest recency and title",
          urls.updateMetadata(from: rankedCopies.tabs)
              && rankedCopies.matchingOpenTab(for: url, index: urls) == rankedCopies.tab(a))
    rankedCopies.navigate(a, to: "https://changed.example.test")
    check("Navigation invalidates the old URL buckets", !urls.updateMetadata(from: rankedCopies.tabs))
    var reassigned = copies.tabs
    reassigned[0].profileID = UUID()
    check("Changing Profile or tab count invalidates URL buckets",
          !urls.updateMetadata(from: reassigned) && !urls.updateMetadata(from: Array(copies.tabs.dropLast())))
    let local = copies.open(url, now: old)
    _ = copies.open(URL(string: "about:blank")!)
    check("A local copy outranks a more recent remote copy", copies.matchingOpenTab(for: url)?.id == local)
    copies.switchSpace(home)
    _ = copies.open(URL(string: "about:blank")!)
    let count = copies.tabs.count
    check(
        "Most recent local copy wins without deleting other copies",
        copies.open(url, reuseExisting: true) == b && copies.tabs.count == count
            && copies.tab(local)?.spaceID == away)

    let ruleTarget = copies.addSpace(title: "Rule target")
    copies.routingRules = [RoutingRule(hostSuffix: "example.test", spaceID: ruleTarget)]
    let preview = copies.openPlan(for: url, from: home, index: TabURLIndex(copies.tabs))
    let routed = copies.open(url, route: true, reuseExisting: true)
    check(
        "Explicit route creates in its Space despite an existing remote copy",
        preview.spaceID == ruleTarget && preview.tabID == nil && copies.tab(routed)?.spaceID == ruleTarget)
    copies.routingRules.append(
        RoutingRule(hostSuffix: "reuse.example.test", spaceID: home, opensInLittleArc: true))
    let little = copies.openPlan(for: url, from: home, index: TabURLIndex(copies.tabs))
    check(
        "Most specific Little Arc route suppresses the existing tab suggestion",
        little.littleArc && little.tabID == nil)
    var state = BrowserState.fresh()
    let firstProfile = state.currentSpace.profileID
    let firstSpace = state.currentSpaceID
    state.profiles[0].searchURLTemplate = "https://first.example.test/?q={searchTerms}"
    let secondProfile = state.addProfile(name: "Second")
    _ = state.addSpace(title: "Second", profileID: secondProfile)
    state.profiles[state.profiles.firstIndex { $0.id == secondProfile }!].searchURLTemplate =
        "https://second.example.test/?q={searchTerms}"
    check(
        "Default search follows the current profile", state.searchURL("words")?.host == "second.example.test")
    check(
        "Transient search keeps the originating profile",
        state.searchURL("words", profileID: firstProfile)?.host == "first.example.test")
    let query = "中文 & + # ?"
    let search = state.searchURL(query, profileID: firstProfile)!
    check(
        "Inherited search query is encoded once",
        URLComponents(url: search, resolvingAgainstBaseURL: false)?.queryItems?.first?.value == query)
    let google = "https://www.google.com/search?q=already-a-url"
    check(
        "Typed Google URL is not reinterpreted as a search query",
        state.searchURL(google)?.absoluteString == google)
    check(
        "Unknown source profile does not fall back to another profile",
        state.searchURL("words", profileID: UUID()) == nil)
    check(
        "Promotion resolves a space in its source profile",
        state.preferredSpaceID(for: firstProfile) == firstSpace)
    state.profiles[0].searchURLTemplate = "javascript:{searchTerms}"
    check(
        "Invalid inherited search scheme falls back to web search",
        state.searchURL("words", profileID: firstProfile)?.host == "www.google.com")

    state.switchSpace(firstSpace)
    let instant = Date(timeIntervalSince1970: 1_800_000_000)
    let ids = (0..<14).map { index in
        state.open(
            URL(string: "https://fixture.example.test/\(index)")!,
            now: instant.addingTimeInterval(Double(index)))
    }
    let groupID = UUID()
    let dictionary: [String: Any] = [
        "id": groupID.uuidString, "arcID": "synthetic-group", "spaceID": firstSpace.uuidString,
        "profileID": firstProfile.uuidString, "location": "pinned", "sortIndex": 0,
        "tabIDs": ids.prefix(3).map(\.uuidString),
        "horizontal": true, "widthFactors": [1.0, 1.0, 1.0],
    ]
    var group = try JSONDecoder().decode(
        BrowserSplitGroup.self, from: JSONSerialization.data(withJSONObject: dictionary))
    state.splitGroups = [group]
    for i in 0..<3 {
        state.tabs[i].splitGroupID = groupID
        state.tabs[i].location = .pinned
        state.tabs[i].suspended = true
    }
    state.select(groupID, now: instant)
    let active = Set(ids.prefix(3))
    let settled = state.tabs.map(\.lastUsedAt).max()!
        .addingTimeInterval(PageActivityPolicy.inactiveInterval + 1)
    check("Three-pane visibility includes every group member", state.presentedTabIDs == active)
    check(
        "Selecting an imported split wakes every mounted pane",
        state.tabs.prefix(3).allSatisfy { !$0.suspended })
    let retained = state.retainedTabIDs(among: Set(ids), now: settled)
    check("Cache eviction protects the third split pane", retained.isSuperset(of: active))
    check("Warm cache respects its total budget", retained.count == 10)
    var tagged = state
    tagged.toggleTag(for: ids[3])
    tagged.toggleTag(for: ids[13])
    check(
        "Tagging the oldest and newest background tabs preserves warm-cache order",
        tagged.retainedTabIDs(among: Set(ids), now: settled) == retained)
    check(
        "Visible panes survive a smaller warm-cache budget",
        state.retainedTabIDs(among: Set(ids), warmLimit: 1, now: settled) == active)
    check(
        "An idle window keeps the panes on screen and drops the warm cache",
        state.retainedTabIDs(among: Set(ids), warmLimit: 0, now: settled) == active)
    check(
        "Idling drops expired tagged pages and keeps the visible panes",
        tagged.retainedTabIDs(among: Set(ids), warmLimit: 0, now: settled) == active)
    let backgroundVisit = state.tab(ids[10])!.lastUsedAt
    let backgroundBudget = PageActivityPolicy.budget(
        rank: state.unattendedRank(of: ids[10], foreground: state.presentedTabIDs), strain: .calm)
    check(
        "A tab stays cached until its own hide window, even when the warm budget is zero",
        state.retainedTabIDs(
            among: Set(ids), warmLimit: 0,
            now: backgroundVisit.addingTimeInterval(backgroundBudget.inactive)
        ).contains(ids[10]))
    check(
        "A tab past its own hide window is no longer kept by an idle window",
        !state.retainedTabIDs(
            among: Set(ids), warmLimit: 0,
            now: backgroundVisit.addingTimeInterval(backgroundBudget.inactive + 1)
        ).contains(ids[10]))
    var closingSpace = state
    let survivingSpace = closingSpace.spaces[1].id
    closingSpace.setLocation(ids[0], .favorite)
    closingSpace.setLocation(ids[3], .pinned)
    closingSpace.switchSpace(survivingSpace)
    closingSpace.select(ids[1], now: instant)
    closingSpace.deleteSpace(firstSpace)
    check("Deleting a Favorite split's home preserves the focused Favorite and its siblings in order",
          closingSpace.currentSpaceID == survivingSpace && closingSpace.selectedTab?.id == ids[1]
              && closingSpace.tabs.map(\.id) == Array(ids.prefix(3))
              && closingSpace.tabs.allSatisfy {
                  $0.spaceID == survivingSpace && $0.location == .favorite && $0.splitGroupID == nil
                      && $0.sortIndex == nil && $0.folderID == nil
              } && closingSpace.activeSplitGroupID == nil && closingSpace.secondaryTabID == nil && valid(closingSpace))
    check("Space removal archives only Today tabs, newest sidebar position first",
          closingSpace.archive.map(\.tab.id) == Array(ids.dropFirst(4).reversed())
              && closingSpace.archive.allSatisfy { !$0.automatic })
    closingSpace.deleteSpace(survivingSpace)
    check("Deleting a Profile's last Space never transfers its Favorites to another Profile",
          closingSpace.tabs.isEmpty && closingSpace.currentSpace.profileID == secondProfile && valid(closingSpace))
    var splitClose = state
    splitClose.setLocation(ids[0], .favorite)
    splitClose.select(ids[3], now: instant)
    for i in 0..<3 { splitClose.tabs[i].suspended = true }
    splitClose.tabs[1].lastUsedAt = .distantPast
    splitClose.split(with: ids[1])
    splitClose.deleteSpace(firstSpace)
    check("Closing a primary pane promotes its Favorite secondary and wakes the surviving split members",
          splitClose.tabs.allSatisfy { !$0.suspended }
              && splitClose.tab(ids[1]).map { $0.lastUsedAt > .distantPast } == true && valid(splitClose))
    var moved = state
    moved.splitGroups?[0].widthFactors = [0.2, 0.3, 0.5]
    moved.select(ids[1], now: instant)
    moved.move(ids[1], to: moved.spaces[1].id)
    moved.select(groupID)
    check(
        "Moving a focused middle pane preserves surviving widths and valid focus",
        moved.splitGroups?.first?.widthFactors == [0.2, 0.5] && moved.selectedTab?.id == ids[0]
            && valid(moved))
    group.tabIDs = Array(ids.prefix(12))
    group.widthFactors = Array(repeating: 1, count: 12)
    state.splitGroups = [group]
    for i in 0..<12 {
        state.tabs[i].splitGroupID = groupID
        state.tabs[i].location = .pinned
        state.tabs[i].suspended = true
    }
    state.select(groupID, now: instant)
    try state.validate()
    check(
        "A visible group larger than the cache budget is retained",
        state.retainedTabIDs(among: Set(ids), now: settled).count == 12)
    state.autoArchive(now: instant.addingTimeInterval(100_000))
    check(
        "Every active split member remains protected from auto archive",
        ids.prefix(12).allSatisfy { state.tab($0) != nil })
    state.setLocation(ids[0], .today)
    let sweep = instant.addingTimeInterval(200_000)
    state.autoArchive(now: sweep)
    check(
        "Active Today split members survive past their own deadline",
        ids.prefix(12).allSatisfy { state.tab($0) != nil })
    _ = state.open(url, now: sweep)
    for i in 1..<12 { state.tabs[i].lastUsedAt = sweep }
    state.autoArchive(now: sweep)
    let archivedPane = state.archive.first { $0.tab.id == ids[0] }
    state.select(groupID, now: sweep)
    check(
        "An inactive split remains selectable when its focused pane expires",
        archivedPane?.automatic == true && state.selectedTab?.id == ids[1])
    let restoredPane = archivedPane.flatMap { state.restore($0.id, now: sweep) }
    check(
        "Restored auto-archived panes reopen as valid standalone tabs",
        restoredPane != nil && state.selectedTab?.id == restoredPane && state.selectedTab?.splitGroupID == nil
            && valid(state))

    var bulk = BrowserState.fresh()
    let profile = bulk.currentSpace.profileID
    bulk.setArchiveAfterHours(0, for: profile)
    bulk.tabs = (0..<1005).map { n in
        BrowserTab(
            spaceID: bulk.currentSpaceID, profileID: profile,
            title: "tab-\(n)", url: url.absoluteString, now: old)
    }
    let before = bulk
    let due = Set(bulk.archiveIntervalCandidates(12, profileID: profile, now: sweep).map(\.id))
    bulk.setArchiveAfterHours(12, for: profile)
    bulk.archiveTabs(due, automatic: true, now: sweep)
    let undo = ArchiveIntervalUndo(before: before, after: bulk, profileID: profile, ids: due)
    check(
        "One sweep keeps all 1005 newly archived tabs recoverable",
        undo.count == 1005 && bulk.archive.count == 1005)
    let later = bulk.open(url)
    _ = bulk.restore(bulk.archive[0].id)
    undo.undo(in: &bulk, now: sweep)
    check(
        "Undo restores the prior interval and skips a manually restored entry",
        bulk.archiveAfterHours == 0 && bulk.archive.isEmpty && bulk.tabs.count == 1006
            && bulk.tab(later) != nil && valid(bulk))
}

private func checkWebsiteFillRules() throws {
    var state = BrowserState.fresh()
    _ = state.addProfile(name: "Other")
    let legacy = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    let url = URL(string: "https://filters.example.test/work?tenant=a#/dictionary")!
    let oldData = Data(#"{"field":"key","text":"fixed","onVisit":false}"#.utf8)
    let oldRule = try JSONDecoder().decode(WebsiteFillRule.self, from: oldData)
    check("A saved single-field rule becomes exactly one fill and keeps its visit setting",
          oldRule.steps == [.init(.fill, target: "key", text: "fixed")] && oldRule.hasEnabledSteps && !oldRule.onVisit)
    let previous = Data(#"{"steps":[{"action":"click","target":"搜索","text":""}]}"#.utf8)
    let previousRule = try JSONDecoder().decode(WebsiteFillRule.self, from: previous)
    check("Existing website steps without a switch stay enabled", previousRule.steps.first?.isEnabled == true)
    var draft = WebsiteFillRule.Step(.fill, target: "key", isEnabled: false)
    let paused = draft.prepared(for: url.absoluteString)
    draft.isEnabled = true
    check("An unfinished paused step can be saved and must be completed when enabled",
          paused?.isEnabled == false && paused?.target == "key" && draft.prepared(for: url.absoluteString) == nil)
    let rule = WebsiteFillRule(steps: oldRule.steps + [
        .init(.click, target: "搜索"), .init(.waitForElement, target: "#results", isEnabled: false), .init(.click, target: "展开"),
        .init(.curl, target: "curl '/api/items'")
    ])
    state.profiles[0].websiteFillRules = [url.absoluteString: rule]
    let saved = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    let imported = try ArcConfigurationPolicy.prepareImport(legacy, preserving: saved)
    check("Ordered website actions survive restart and reimport only in their own profile",
          legacy.profiles.allSatisfy { $0.websiteFillRules == nil }
              && imported.profiles[0].websiteFillRules?[url.absoluteString] == rule
              && imported.profiles[1].websiteFillRules == nil)
    let snapshot = try ArcWorkspaceSnapshot(legacy).applying(to: saved, incoming: legacy, now: Date())
    check("Applying an Arc workspace keeps Replica automations in the matching Profile",
          snapshot.profiles[0].websiteFillRules == saved.profiles[0].websiteFillRules
              && snapshot.profiles[1].websiteFillRules == nil)
    let replacement = try ArcConfigurationPolicy.prepareImport(.fresh(), preserving: saved)
    let owner = saved.profiles[0].id
    check("A Profile with only automation rules remains reachable after reimport",
          replacement.profiles.first(where: { $0.id == owner })?.websiteFillRules?[url.absoluteString] == rule
              && replacement.spaces.contains { $0.profileID == owner }
              && replacement.profiles.first?.websiteFillRules == nil)
    func adopt(_ incoming: BrowserState) -> [BrowserProfile] {
        let remote = CloudSyncEnvelope(deviceID: UUID(), revision: 2, updatedAt: Date(), state: incoming)
        return CloudSessionSync.adopt(remote, keeping: UUID(), enabled: true,
                                      localProfiles: BrowserStateIndex(saved).profiles).profiles
    }
    var cleared = legacy
    cleared.profiles[0].websiteFillRules = [:]
    let adopted = adopt(legacy)
    check("Older cloud snapshots preserve workflows by Profile and explicit deletion still clears them",
          adopted[0].websiteFillRules == saved.profiles[0].websiteFillRules && adopted[1].websiteFillRules == nil
              && adopt(cleared)[0].websiteFillRules == [:])
    let lookup = saved.profiles[0].websiteFillRules ?? [:]
    func match(_ address: String) -> WebsiteFillRule? {
        WebsiteFillRule.address(for: URL(string: address)).flatMap { lookup[$0] }
    }
    check("Website input rules match the full origin, tenant and fragment",
          match("https://FILTERS.example.test:443/work?tenant=a#/dictionary") == rule
              && match("https://filters.example.test/work?tenant=b#/dictionary") == nil
              && match("https://filters.example.test/work?tenant=a#/other") == nil
              && match("http://filters.example.test/work?tenant=a#/dictionary") == nil
              && WebsiteFillRule.address(for: URL(string: "file:///tmp/form")) == nil)
}

private func checkTabStyleRules() throws {
    var state = BrowserState.fresh()
    let location = URL(string: "https://work.example.test/Project/tasks?view=board#today")!
    let id = state.open(location)
    let icon: JSONValue = .object(["emoji_v2": .string("🧪")])
    let root = TabStyleRule(urlPrefix: "work.example.test", backgroundHex: "#cdf0e2", iconPrefix: nil)!
    let project = TabStyleRule(
        urlPrefix: " HTTPS://WORK.example.test:443/Project/ ", backgroundHex: "", iconPrefix: icon)!
    let view = TabStyleRule(
        urlPrefix: "work.example.test/Project/tasks?view=board#", backgroundHex: "183D2F", iconPrefix: icon)!
    let legacy = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    check("An older session has no automatic tab styling", legacy.tabStyleRules == nil)
    state.tabStyleRules = [view, project, root]
    func style() -> TabStyleRule? { state.tab(id).flatMap { state.tabStyle(for: $0) } }
    check(
        "The longest URL prefix wins regardless of rule order, including a query and fragment",
        style() == view && root.urlPrefix == "https://work.example.test/" && root.backgroundHex == "CDF0E2")
    state.setLocation(id, .pinned)
    state.setIcon(.object(["symbol": .string("star")]), for: .tab(id))
    state.toggleTag(for: id)
    state.navigate(id, to: "https://WORK.EXAMPLE.test/Project/inbox")
    check(
        "A pinned tab uses its current URL for the prefix and retains its own icon and Tag",
        style() == project && style()?.backgroundHex == nil && style()?.iconPrefix == icon
            && state.tab(id)?.arcIcon?["symbol"].string == "star" && state.tab(id)?.isTagged == true)
    state.navigate(id, to: "https://work.example.test/project/inbox")
    check("A differently cased path falls back to the host rule", style() == root)
    for address in [
        "https://work.example.test.other.test/Project/", "http://work.example.test/Project/",
        "https://work.example.test:8443/Project/",
    ] {
        state.navigate(id, to: address)
        check("A different origin has no style at \(address)", style() == nil)
    }
    state.close(id)
    check("Suspending a pin restores the style of its saved address", style() == view)
    check(
        "Localhost and paths containing spaces use the browser's URL spelling",
        TabStyleRule(urlPrefix: "localhost:8080/app", backgroundHex: "", iconPrefix: icon)?.urlPrefix
            == "http://localhost:8080/app"
            && TabStyleRule(
                urlPrefix: "https://work.example.test/Shared Team/", backgroundHex: "", iconPrefix: icon)?
                .urlPrefix
                == "https://work.example.test/Shared%20Team/"
    )
    let saved = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    let imported = try ArcConfigurationPolicy.prepareImport(.fresh(), preserving: saved)
    check(
        "Tab style settings survive session reload and workspace reimport",
        saved.tabStyleRules == state.tabStyleRules && imported.tabStyleRules == saved.tabStyleRules)
    check(
        "An empty prefix, search, invalid color or empty style cannot become a rule",
        TabStyleRule(urlPrefix: "  ", backgroundHex: "FFFFFF", iconPrefix: icon) == nil
            && TabStyleRule(urlPrefix: "search terms", backgroundHex: "", iconPrefix: icon) == nil
            && TabStyleRule(urlPrefix: root.urlPrefix, backgroundHex: "#BADHEX", iconPrefix: icon) == nil
            && TabStyleRule(urlPrefix: root.urlPrefix, backgroundHex: "", iconPrefix: nil) == nil)
}

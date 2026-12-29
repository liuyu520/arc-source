import Foundation

public struct BrowserState: Codable, Equatable, Sendable {
    public var schemaVersion: Int = 1
    public var profiles: [BrowserProfile]
    public var spaces: [Space]
    public var tabs: [BrowserTab]
    public var folders: [TabFolder] = []
    public var archive: [ArchivedTab] = []
    public var history: [HistoryEntry] = []
    public var downloadRecords: [DownloadRecord]?
    public var boosts: [Boost] = []
    public var routingRules: [RoutingRule] = []
    // nil follows the source Arc preference until the user edits this particular setting.
    public var littleArcGlobalShortcut: Bool?
    public var littleArcModifierClick: Bool?
    public var littleArcExternalLinks: Bool?
    public var littleArcArchiveInterval: TabArchiveInterval?
    public var tabStyleRules: [TabStyleRule]?
    /// 「资源缓存」: 这些前缀开头的静态资源由应用缓存直接提供。
    public var staticResourceCacheRules: [StaticResourceCacheRule]?
    public var cloudSync: CloudSyncBookmark?
    public var websiteAutomationPaused: Bool?
    public var splitGroups: [BrowserSplitGroup]?
    public var arcItems: [ArcPreservedItem]?
    public var arcImport: ArcImportMetadata?
    public var arcFollow: ArcFollowState?
    public var arcConfigurationMode: ArcConfigurationMode?
    public var sidebarWidth: Double?
    public var activeSplitGroupID: UUID?
    public var currentSpaceID: UUID
    public var selectedTabs: [String: UUID] = [:]
    public var secondaryTabID: UUID?
    public var splitVertical: Bool = true
    public var sidebarVisible: Bool = true
    /// 「标记的页面启动时自动载入」. nil, on a session saved before the switch existed, still loads them.
    public var loadsTaggedOnLaunch: Bool?
    public var taggedPagesLoadOnLaunch: Bool { loadsTaggedOnLaunch != false }
    /// 「复用原版 Arc 的浏览器 Cookie」. nil, on a session saved before the switch existed, still reuses them.
    public var reusesArcCookies: Bool?
    public var arcCookiesReused: Bool { reusesArcCookies != false }
    /// 「标记的标签悬浮时自动切换」. nil, on a session saved before the switch existed, still switches.
    public var selectsTaggedOnHover: Bool?
    public var taggedTabsSwitchOnHover: Bool { selectsTaggedOnHover != false }
    /// 「新建的文件夹默认折叠」. nil keeps new folders open, as they always were.
    public var newFoldersStartCollapsed: Bool?
    public var newFolderStartsCollapsed: Bool { newFoldersStartCollapsed == true }
    /// 「新建文件夹的默认图标」. nil keeps the plain folder symbol.
    public var defaultFolderIcon: JSONValue?
    /// Replica shortcut overrides in the same `userOverrides` shape as `StorableKeyBindings.json`.
    public var replicaKeyBindings: JSONValue?
    /// History-backed folders. nil on sessions saved before live folders existed.
    public var liveFolderRules: [LiveFolderRule]?
    /// Local notes. Not the original Easel canvas.
    public var notes: [LocalNote]?
    /// Filenames kept beside the session file. nil when the tray has never been used.
    public var trayFiles: [TrayFile]?
    /// Local drawing pages. nil on sessions saved before the canvas existed.
    public var canvases: [LocalCanvas]?
    /// Origins that stay loaded. nil on sessions saved before the list existed.
    /// Not an Arc field; importing Arc keeps the copy already on this Mac.
    public var residentWebsites: [ResidentWebsite]?
    /// Overrides for the visit clocks that decide suspending and hiding. nil keeps
    /// the standard table in `PageActivityPolicy`.
    public var pageActivityTiming: PageActivityPolicy.Timing?
    public var defaultProfile: BrowserProfile {
        profiles.first { $0.arcProfilePath == "Default" } ?? profiles[0]
    }
    public func archiveAfterHours(for profileID: UUID) -> Double {
        profiles.first { $0.id == profileID }?.archiveHoursOverride
            ?? defaultProfile.archiveHoursOverride ?? TabArchiveInterval.twelveHours.hours
    }
    public mutating func setArchiveAfterHours(_ hours: Double?, for profileID: UUID) {
        guard let i = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        profiles[i].archiveHoursOverride = hours
    }
    public var archiveAfterHours: Double {
        get { archiveAfterHours(for: currentSpace.profileID) }
        set { setArchiveAfterHours(newValue, for: currentSpace.profileID) }
    }

    public init(profiles: [BrowserProfile], spaces: [Space], tabs: [BrowserTab] = [], currentSpaceID: UUID) {
        self.profiles = profiles
        self.spaces = spaces
        self.tabs = tabs
        self.currentSpaceID = currentSpaceID
    }

    public static func fresh() -> BrowserState {
        let profile = BrowserProfile(name: "默认")
        let personal = Space(profileID: profile.id, title: "个人", icon: "sparkles", color: "DBD4EF")
        let work = Space(profileID: profile.id, title: "工作", icon: "briefcase", color: "CADFD8")
        return BrowserState(profiles: [profile], spaces: [personal, work], currentSpaceID: personal.id)
    }

    private var selectedSpace: Space? { spaces.first { $0.id == currentSpaceID } }
    public var currentSpace: Space { selectedSpace ?? spaces[0] }
    public var visibleTabs: [BrowserTab] { visibleTabs(in: currentSpaceID) }
    public func visibleTabs(in spaceID: UUID) -> [BrowserTab] {
        guard let space = spaces.first(where: { $0.id == spaceID }) else { return [] }
        return tabs.filter { $0.isVisible(in: space) }
    }
    private func visibleTabIndex(_ id: UUID?, in spaceID: UUID) -> Int? {
        guard let id, let space = spaces.first(where: { $0.id == spaceID }) else { return nil }
        return tabs.firstIndex { $0.id == id && $0.isVisible(in: space) }
    }
    public var selectedTab: BrowserTab? {
        visibleTabIndex(selectedTabs[currentSpaceID.uuidString], in: currentSpaceID).map { tabs[$0] }
    }
    public var secondaryTab: BrowserTab? {
        guard secondaryTabID != selectedTabs[currentSpaceID.uuidString] else { return nil }
        return visibleTabIndex(secondaryTabID, in: currentSpaceID).map { tabs[$0] }
    }
    public func tab(_ id: UUID) -> BrowserTab? { tabs.first { $0.id == id } }

    @discardableResult public mutating func open(
        _ url: URL, title: String? = nil, route: Bool = false, reuseExisting: Bool = false, now: Date = Date()
    ) -> UUID {
        let plan = openPlan(for: url, from: currentSpaceID, route: route, reuse: reuseExisting)
        return open(url, in: plan, title: title, now: now)
    }

    @discardableResult public mutating func open(
        _ url: URL, in plan: OpenPlan, title: String? = nil,
        now: Date = Date()
    ) -> UUID {
        if currentSpaceID != plan.spaceID { switchSpace(plan.spaceID) }
        if let id = plan.tabID {
            select(id, now: now)
            return id
        }
        let tab = BrowserTab(
            spaceID: currentSpaceID, profileID: currentSpace.profileID,
            title: title ?? url.host ?? "新标签页", url: url.absoluteString, now: now)
        tabs.append(tab)
        select(tab.id, now: now)
        return tab.id
    }

    public struct OpenPlan {
        public let spaceID: UUID
        public let tabID: UUID?
        public let littleArc: Bool
    }

    public func openPlan(
        for url: URL, from source: UUID, route: Bool = true, external: Bool = false,
        reuse: Bool = true, index: TabURLIndex? = nil, spaceOnly: Bool = false
    ) -> OpenPlan {
        let rule = route ? routedOpen(for: url) ?? (external ? externalDestination(url) : nil) : nil
        let destination: UUID
        switch rule {
        case .littleArc: return OpenPlan(spaceID: source, tabID: nil, littleArc: true)
        case .space(let id): destination = id
        case nil: destination = source
        }
        let match =
            reuse
            ? matchingOpenTab(
                for: url, spaceID: destination, localOnly: rule != nil || spaceOnly, index: index) : nil
        let spaceID = match.flatMap { $0.location == .favorite ? nil : $0.spaceID } ?? destination
        return OpenPlan(spaceID: spaceID, tabID: match?.id, littleArc: false)
    }

    /// Replica rules only. Imported Arc defaults stay on the external-link path.
    public func routedOpen(for url: URL) -> ArcExternalDestination? {
        guard let host = url.host, !host.isEmpty else { return nil }
        guard
            let rule = routingRules.filter({ $0.matches(host) }).max(by: {
                $0.hostSuffix.count < $1.hostSuffix.count
            }), spaces.contains(where: { $0.id == rule.spaceID })
        else { return nil }
        return rule.opensInLittleArc == true ? .littleArc : .space(rule.spaceID)
    }

    public func matchingOpenTab(
        for url: URL, spaceID: UUID? = nil, localOnly: Bool = false, index: TabURLIndex? = nil
    ) -> BrowserTab? {
        let space = spaces.first { $0.id == (spaceID ?? currentSpaceID) } ?? currentSpace
        let key = Self.tabURLKey(url.absoluteString)
        let profileID = space.profileID
        let selectedID = selectedTabs[space.id.uuidString]
        var best: BrowserTab?
        var bestIsLocal = false
        let candidates =
            index?.tabs(profile: profileID, key: key)
            ?? tabs.filter {
                $0.profileID == profileID && Self.tabURLKey($0.url) == key
            }
        for tab in candidates {
            let isLocal = tab.spaceID == space.id || tab.location == .favorite
            if localOnly && !isLocal { continue }
            if isLocal && tab.id == selectedID { return tab }
            if let best,
                (bestIsLocal && !isLocal)
                    || (bestIsLocal == isLocal && best.lastUsedAt >= tab.lastUsedAt)
            {
                continue
            }
            best = tab
            bestIsLocal = isLocal
        }
        return best
    }

    static func tabURLKey(_ text: String) -> String {
        guard let parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(),
            scheme == "https" || scheme == "http"
        else { return text }
        return parts.normalizedTabAddress ?? text
    }

    public mutating func select(_ id: UUID, now: Date = Date()) {
        if let group = splitGroups?.first(where: { $0.id == id }),
            let first = group.focusedTabID.flatMap({ group.tabIDs.contains($0) ? $0 : nil })
                ?? group.tabIDs.first
        {
            select(first, now: now)
            return
        }
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        if selectedSpace.map({ tabs[index].isVisible(in: $0) }) != true { switchSpace(tabs[index].spaceID) }
        if secondaryTabID == id { secondaryTabID = selectedTab?.id }
        selectedTabs[currentSpaceID.uuidString] = id
        tabs[index].lastUsedAt = now
        tabs[index].suspended = false
        if let groupID = tabs[index].splitGroupID,
            let i = splitGroups?.firstIndex(where: { $0.id == groupID })
        {
            activeSplitGroupID = groupID
            let group = splitGroups![i]
            splitGroups?[i].focusedTabID = id
            let members = Set(group.tabIDs)
            for i in tabs.indices where members.contains(tabs[i].id) { tabs[i].suspended = false }
            secondaryTabID = group.tabIDs.first { $0 != id }
        } else {
            activeSplitGroupID = nil
        }
    }

    public mutating func switchSpace(_ id: UUID) {
        guard spaces.contains(where: { $0.id == id }) else { return }
        currentSpaceID = id
        secondaryTabID = nil
        activeSplitGroupID = nil
        if let selected = selectedTabs[id.uuidString], visibleTabIndex(selected, in: id) == nil {
            selectedTabs.removeValue(forKey: id.uuidString)
        }
    }

    public mutating func navigate(
        _ id: UUID, to url: String, title: String? = nil, now: Date = Date(), recordHistory: Bool = true
    ) {
        guard let i = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs[i].url = url
        tabs[i].lastUsedAt = now
        if let title, !title.isEmpty, tabs[i].customTitle == nil,
            tabs[i].arcID == nil || tabs[i].location == .today
        {
            tabs[i].title = title
        }
        if recordHistory, url != "about:blank" {
            let profile = tabs[i].profileID
            let limit = profiles.first { $0.id == profile }?.historyLimitOverride ?? 1000
            var remaining = max(1, limit) - 1
            history.removeAll { entry in
                guard entry.profileID == profile else { return false }
                guard remaining > 0, entry.url != url else { return true }
                remaining -= 1
                return false
            }
            history.insert(
                HistoryEntry(profileID: profile, url: url, title: tabs[i].title, visitedAt: now), at: 0)
        }
    }

    public mutating func setLocation(_ id: UUID, _ location: TabLocation) {
        guard let i = tabs.firstIndex(where: { $0.id == id }) else { return }
        if let groupID = tabs[i].splitGroupID, let gi = splitGroups?.firstIndex(where: { $0.id == groupID }) {
            splitGroups?[gi].location = location
            if location != .pinned { splitGroups?[gi].parentID = nil }
            for j in tabs.indices where tabs[j].splitGroupID == groupID {
                tabs[j].location = location
                if location != .pinned { tabs[j].folderID = nil }
                tabs[j].pinnedURL = location == .today ? nil : tabs[j].pinnedURL ?? tabs[j].url
            }
            repairSelections()
            return
        }
        if tabs[i].location == .favorite, location != .favorite, let space = selectedSpace,
            tabs[i].isVisible(in: space)
        {
            tabs[i].spaceID = space.id
            tabs[i].profileID = space.profileID
        }
        tabs[i].location = location
        tabs[i].folderID = nil
        tabs[i].pinnedURL = location == .today ? nil : tabs[i].pinnedURL ?? tabs[i].url
        repairSelections()
    }

    public mutating func renameTab(_ id: UUID, title: String) {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            let i = tabs.firstIndex(where: { $0.id == id })
        else { return }
        tabs[i].title = title
        tabs[i].customTitle = title
    }

    public mutating func setIcon(_ icon: JSONValue?, for target: SidebarIconTarget) {
        switch target {
        case .tab(let id):
            guard let i = tabs.firstIndex(where: { $0.id == id }), tabs[i].location != .today else { return }
            tabs[i].arcIcon = icon
        case .folder(let id):
            guard let i = folders.firstIndex(where: { $0.id == id }) else { return }
            folders[i].arcIcon = icon
        case .space(let id):
            guard let i = spaces.firstIndex(where: { $0.id == id }) else { return }
            spaces[i].arcIcon = icon
            // Imported Spaces also store the original symbol as their fallback.
            if icon == nil, spaces[i].arcID != nil { spaces[i].icon = "square.stack" }
        case .folderDefault:
            defaultFolderIcon = icon
        }
    }

    public mutating func resetPinned(_ id: UUID) {
        guard let i = tabs.firstIndex(where: { $0.id == id }), let url = tabs[i].pinnedURL else { return }
        tabs[i].url = url
        tabs[i].suspended = false
    }

    public mutating func close(_ id: UUID, now: Date = Date()) {
        guard let i = tabs.firstIndex(where: { $0.id == id }) else { return }
        if tabs[i].location == .today {
            archiveTab(id, automatic: false, now: now)
        } else {
            tabs[i].suspended = true
            if let original = tabs[i].pinnedURL { tabs[i].url = original }
            for key in Array(selectedTabs.keys) where selectedTabs[key] == id {
                selectedTabs.removeValue(forKey: key)
            }
            if secondaryTabID == id { secondaryTabID = nil }
            if let groupID = tabs[i].splitGroupID, groupID == activeSplitGroupID {
                activeSplitGroupID = nil
                secondaryTabID = nil
            }
        }
    }

    public mutating func remove(_ id: UUID) {
        removeTabs([id])
    }

    mutating func removeTabs(_ ids: Set<UUID>) {
        tabs.removeAll { ids.contains($0.id) }
        detachSplitMembers(ids)
        repairSelections()
    }

    private mutating func detachSplitMembers(_ ids: Set<UUID>) {
        for var group in splitGroups ?? [] where !ids.isDisjoint(with: group.tabIDs) {
            let remaining = group.tabIDs.indices.filter { !ids.contains(group.tabIDs[$0]) }
            guard remaining.count >= 2 else {
                dissolveGroup(group.id)
                continue
            }
            if !group.widthFactors.isEmpty {
                group.widthFactors = remaining.map {
                    group.widthFactors.indices.contains($0) ? group.widthFactors[$0] : 1
                }
            }
            group.tabIDs = remaining.map { group.tabIDs[$0] }
            if !group.tabIDs.contains(where: { $0 == group.focusedTabID }) {
                group.focusedTabID = group.tabIDs.first
            }
            if let index = splitGroups?.firstIndex(where: { $0.id == group.id }) {
                splitGroups?[index] = group
            }
        }
    }

    public mutating func dissolveGroup(_ id: UUID) {
        guard let group = splitGroups?.first(where: { $0.id == id }) else { return }
        for i in tabs.indices where tabs[i].splitGroupID == id {
            tabs[i].splitGroupID = nil
            tabs[i].sortIndex = group.sortIndex
        }
        splitGroups?.removeAll { $0.id == id }
        if activeSplitGroupID == id {
            activeSplitGroupID = nil
            secondaryTabID = nil
        }
    }

    public mutating func archiveTab(_ id: UUID, automatic: Bool, now: Date = Date()) {
        archiveTabs([id], automatic: automatic, now: now)
    }

    public mutating func archiveTabs(_ ids: Set<UUID>, automatic: Bool, now: Date = Date()) {
        guard !ids.isEmpty else { return }
        let batch = tabs.filter { ids.contains($0.id) && $0.location == .today }
        prependToArchive(batch, automatic: automatic, now: now)
        removeTabs(Set(batch.map(\.id)))
    }

    public mutating func archiveLittleArc(_ tab: BrowserTab, automatic: Bool, now: Date = Date()) {
        guard spaces.contains(where: { $0.id == tab.spaceID && $0.profileID == tab.profileID }),
            let url = URL(string: tab.url), ["http", "https"].contains(url.scheme?.lowercased()),
            url.host != nil
        else { return }
        prependToArchive([tab], automatic: automatic, now: now, fromLittleArc: true)
    }

    private mutating func prependToArchive(
        _ batch: [BrowserTab], automatic: Bool, now: Date, fromLittleArc: Bool? = nil
    ) {
        guard !batch.isEmpty else { return }
        archive.insert(
            contentsOf: batch.reversed().map {
                ArchivedTab(tab: $0, archivedAt: now, automatic: automatic, fromLittleArc: fromLittleArc)
            },
            at: 0)
    }

    @discardableResult public mutating func restore(_ archiveID: UUID, now: Date = Date()) -> UUID? {
        guard let i = archive.firstIndex(where: { $0.id == archiveID }) else { return nil }
        var tab = archive.remove(at: i).tab
        if !spaces.contains(where: { $0.id == tab.spaceID }) {
            tab.spaceID = currentSpaceID
            tab.profileID = currentSpace.profileID
        }
        tab.id = UUID()
        tab.lastUsedAt = now
        tab.suspended = false
        tab.folderID = nil
        tab.splitGroupID = nil
        tabs.append(tab)
        select(tab.id, now: now)
        return tab.id
    }

    public mutating func autoArchive(now: Date = Date()) {
        archiveTabs(Set(tabsDueForArchive(now: now).map(\.id)), automatic: true, now: now)
    }

    public func tabsDueForArchive(now: Date = Date(), profiles: Set<UUID>? = nil) -> [BrowserTab] {
        let protected = presentedTabIDs
        var intervals: [UUID: Double] = [:]
        return tabs.filter { tab in
            guard tab.location == .today, !tab.isKeptActive, !protected.contains(tab.id),
                profiles?.contains(tab.profileID) != false
            else { return false }
            let profileID = tab.profileID
            if intervals[profileID] == nil { intervals[profileID] = archiveAfterHours(for: profileID) }
            guard let hours = intervals[profileID], hours > 0 else { return false }
            let lastUsed = max(tab.lastUsedAt, tab.importedAt ?? .distantPast)
            return now.timeIntervalSince(lastUsed) >= hours * 3600
        }
    }

    public mutating func move(_ id: UUID, to spaceID: UUID, folderID: UUID? = nil) {
        guard let i = tabs.firstIndex(where: { $0.id == id }),
            let target = spaces.first(where: { $0.id == spaceID })
        else { return }
        if tabs[i].splitGroupID != nil {
            detachSplitMembers([id])
        }
        let folder = folderID.flatMap { id in
            folders.contains(where: { $0.id == id && $0.spaceID == spaceID }) ? id : nil
        }
        tabs[i].move(to: target, folderID: folder)
        repairSelections()
    }

    public mutating func reorder(_ source: UUID, before target: UUID) {
        guard source != target, let from = tabs.firstIndex(where: { $0.id == source }),
            let toTab = tab(target)
        else { return }
        var siblings = sidebarEntries(
            parentID: toTab.folderID, location: toTab.location, spaceID: toTab.spaceID
        ).map(\.id)
        siblings.removeAll { $0 == source }
        if let index = siblings.firstIndex(of: target) { siblings.insert(source, at: index) }
        let moved = tabs.remove(at: from)
        guard let to = tabs.firstIndex(where: { $0.id == target }) else { return }
        tabs.insert(moved, at: to)
        move(source, to: toTab.spaceID, folderID: toTab.folderID)
        setLocation(source, toTab.location)
        if let folder = toTab.folderID { move(source, to: toTab.spaceID, folderID: folder) }
        let ranks = Dictionary(
            siblings.enumerated().map { ($0.element, $0.offset) },
            uniquingKeysWith: { _, last in last })
        func applyRanks<T: Identifiable>(_ items: inout [T], _ setRank: (inout T, Int) -> Void)
        where T.ID == UUID {
            var remaining = ranks
            for i in items.indices {
                if let rank = remaining.removeValue(forKey: items[i].id) { setRank(&items[i], rank) }
            }
        }
        applyRanks(&tabs) { $0.sortIndex = $1 }
        applyRanks(&folders) { $0.sortIndex = $1 }
        if splitGroups != nil { applyRanks(&splitGroups!) { $0.sortIndex = $1 } }
        if arcItems != nil { applyRanks(&arcItems!) { $0.sortIndex = $1 } }
    }

    @discardableResult public mutating func addSpace(
        title: String, profileID: UUID? = nil, color: String = "D8D1EF", icon: String = "square.stack"
    ) -> UUID {
        let profile = profileID.flatMap { id in profiles.first { $0.id == id } } ?? profiles[0]
        let space = Space(profileID: profile.id, title: title, icon: icon, color: color)
        spaces.append(space)
        switchSpace(space.id)
        return space.id
    }

    @discardableResult public mutating func addProfile(name: String) -> UUID {
        let profile = BrowserProfile(name: name)
        profiles.append(profile)
        return profile.id
    }

    public mutating func deleteSpace(_ id: UUID) {
        guard spaces.count > 1, let space = spaces.first(where: { $0.id == id }) else { return }
        let target = spaces.first { $0.id != id }!
        let sameProfile = spaces.first { $0.id != id && $0.profileID == space.profileID }
        // A secondary pane can itself belong to a split. If closing the primary promotes
        // it, select() wakes the members still grouped at that point in sidebar order.
        if currentSpaceID == id, let secondary = secondaryTab, secondary.spaceID == id,
            let group = secondary.splitGroupID
        {
            archiveTabs(
                Set(tabs.lazy.filter { $0.spaceID == id && $0.location == .today }.map(\.id)),
                automatic: false)
            let primary = selectedTab?.id
            let panes = tabs.filter { $0.spaceID == id && ($0.id == primary || $0.splitGroupID == group) }
            for tab in panes {
                if tab.location == .favorite, let sameProfile {
                    move(tab.id, to: sameProfile.id)
                } else {
                    remove(tab.id)
                }
            }
        }
        var today: [BrowserTab] = []
        tabs = tabs.compactMap { tab in
            guard tab.spaceID == id else { return tab }
            if tab.location == .today { today.append(tab) }
            guard tab.location == .favorite, let sameProfile else { return nil }
            var favorite = tab
            favorite.move(to: sameProfile, folderID: nil)
            return favorite
        }
        prependToArchive(today, automatic: false, now: Date())
        // Split members always belong to the group's Space, including cross-Space Favorites.
        if activeSplitGroup?.spaceID == id {
            activeSplitGroupID = nil
            secondaryTabID = nil
        }
        // Closing a primary pane promotes its surviving secondary before leaving this Space.
        if currentSpaceID == id && secondaryTabID != nil { repairSelections() }
        spaces.removeAll { $0.id == id }
        removeFolders(Set(folders.filter { $0.spaceID == id }.map(\.id)))
        splitGroups?.removeAll { $0.spaceID == id }
        arcItems?.removeAll { $0.spaceID == id }
        routingRules.removeAll { $0.spaceID == id }
        selectedTabs.removeValue(forKey: id.uuidString)
        if currentSpaceID == id { switchSpace(target.id) }
        repairSelections()
    }

    public mutating func deleteFolder(_ id: UUID) {
        let parent = folders.first { $0.id == id }?.parentID
        removeFolders([id])
        for i in tabs.indices where tabs[i].folderID == id { tabs[i].folderID = parent }
        for i in folders.indices where folders[i].parentID == id { folders[i].parentID = parent }
        if splitGroups != nil {
            for i in splitGroups!.indices where splitGroups![i].parentID == id {
                splitGroups![i].parentID = parent
            }
        }
        if arcItems != nil {
            for i in arcItems!.indices where arcItems![i].parentID == id { arcItems![i].parentID = parent }
        }
    }

    /// Tabs filed directly in `folder` and the folders directly below it: what `deleteFolder` lifts.
    public func folderContents(_ folder: UUID) -> (tabs: Int, folders: Int) {
        (
            tabs.filter { $0.folderID == folder }.count,
            folders.filter { $0.parentID == folder }.count
        )
    }

    public mutating func renameFolder(_ id: UUID, title: String) {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, let i = folders.firstIndex(where: { $0.id == id }) else { return }
        folders[i].title = title
    }

    /// Adds a folder below `parentID` in the current Space. It takes the default icon and the default
    /// open state; the parent is opened so the new row shows.
    @discardableResult public mutating func addFolder(titled title: String, parentID: UUID?) -> UUID? {
        if let parentID, !folders.contains(where: { $0.id == parentID && $0.spaceID == currentSpaceID }) {
            return nil
        }
        var folder = TabFolder(spaceID: currentSpaceID, title: title)
        folder.parentID = parentID
        folder.collapsed = newFolderStartsCollapsed
        folder.arcIcon = defaultFolderIcon
        folders.append(folder)
        if let parentID { setFolderCollapsed([parentID], false) }
        return folder.id
    }

    /// `root` and every folder below it.
    public func folderTree(_ root: UUID) -> [UUID] {
        var tree: [UUID] = []
        var frontier = [root]
        var seen = Set<UUID>()
        while let id = frontier.popLast() {
            guard seen.insert(id).inserted, folders.contains(where: { $0.id == id }) else { continue }
            tree.append(id)
            frontier.append(contentsOf: folders.filter { $0.parentID == id }.map(\.id))
        }
        return tree
    }

    /// True when `root` and every folder below it are open.
    public func folderTreeIsOpen(_ root: UUID) -> Bool {
        folderTree(root).allSatisfy { id in folders.first { $0.id == id }?.collapsed == false }
    }

    public mutating func setFolderCollapsed(_ ids: [UUID], _ collapsed: Bool) {
        for i in folders.indices where ids.contains(folders[i].id) {
            folders[i].collapsed = collapsed
        }
    }

    /// Opens `root` and every folder below it, or closes them all when they are all open already.
    public mutating func toggleFolderTree(_ root: UUID) {
        let ids = folderTree(root)
        guard !ids.isEmpty else { return }
        setFolderCollapsed(ids, folderTreeIsOpen(root))
    }

    private mutating func removeFolders(_ ids: Set<UUID>) {
        folders.removeAll { ids.contains($0.id) }
        liveFolderRules?.removeAll { ids.contains($0.folderID) }
    }

    public mutating func split(with id: UUID) {
        guard let i = visibleTabIndex(id, in: currentSpaceID), selectedTabs[currentSpaceID.uuidString] != id
        else { return }
        secondaryTabID = id
        activeSplitGroupID = nil
        tabs[i].suspended = false
    }

    /// Shows `ids` side by side in the current Space. Two tabs take the plain split; three or more form
    /// a split group filed where the first tab sits. Tabs of another Profile or Space are left out.
    public mutating func openSplit(_ ids: [UUID]) {
        let space = currentSpace
        var members: [BrowserTab] = []
        for id in ids {
            guard let tab = tab(id), tab.isVisible(in: space), tab.profileID == space.profileID,
                !members.contains(where: { $0.id == tab.id })
            else { continue }
            members.append(tab)
        }
        guard let first = members.first else { return }
        guard members.count > 1 else {
            select(first.id)
            return
        }
        for member in members where member.splitGroupID != nil { detachSplitMembers([member.id]) }
        let memberIDs = Set(members.map(\.id))
        for i in tabs.indices where memberIDs.contains(tabs[i].id) {
            tabs[i].splitGroupID = nil
            tabs[i].suspended = false
        }
        select(first.id)
        guard members.count > 2 else {
            split(with: members[1].id)
            return
        }
        let groupID = UUID()
        for i in tabs.indices where memberIDs.contains(tabs[i].id) { tabs[i].splitGroupID = groupID }
        splitGroups =
            (splitGroups ?? []) + [
                BrowserSplitGroup(
                    id: groupID, arcID: "", spaceID: space.id, profileID: space.profileID,
                    parentID: first.folderID, title: nil, location: first.location,
                    sortIndex: first.sortIndex ?? 0, tabIDs: members.map(\.id),
                    horizontal: !splitVertical,
                    widthFactors: Array(repeating: 1 / Double(members.count), count: members.count),
                    focusedTabID: first.id)
            ]
        select(first.id)
    }

    public mutating func toggleSplitOrientation() {
        if let id = activeSplitGroupID, let index = splitGroups?.firstIndex(where: { $0.id == id }) {
            splitGroups?[index].horizontal.toggle()
        } else {
            splitVertical.toggle()
        }
    }

    public mutating func repairSelections() {
        for (key, id) in selectedTabs
        where UUID(uuidString: key).flatMap({ visibleTabIndex(id, in: $0) }) == nil {
            selectedTabs.removeValue(forKey: key)
        }
        if selectedTab == nil, let survivor = secondaryTab {
            select(survivor.id)
        }
        if secondaryTab == nil { secondaryTabID = nil }
        if let groupID = activeSplitGroupID {
            let primary = selectedTabs[currentSpaceID.uuidString]
            let group = splitGroups?.first { $0.id == groupID }
            if group?.tabIDs.contains(where: { $0 == primary }) != true { activeSplitGroupID = nil }
        }
    }

    /// Mute is a tab-level preference inherited from the original `savedMuteStatus`; nil means
    /// "never chosen" and is treated as unmuted.
    public mutating func setMuted(_ muted: Bool, for id: UUID) {
        guard let i = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs[i].muted = muted ? true : nil
    }

    public mutating func toggleKeepActive(for id: UUID) {
        guard let i = tabs.firstIndex(where: { $0.id == id }) else { return }
        let enable = !tabs[i].isKeptActive
        tabs[i].keepActive = enable ? true : nil
        if enable { tabs[i].suspended = false }
    }

    public mutating func toggleTag(for id: UUID) {
        guard let i = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs[i].tagged = tabs[i].isTagged ? nil : true
    }

    /// Full volume is stored as nil so older sessions and untouched tabs stay unchanged.
    public mutating func setMediaVolume(_ volume: Double, for id: UUID) {
        guard let i = tabs.firstIndex(where: { $0.id == id }), volume.isFinite else { return }
        let clamped = min(1, max(0, volume))
        tabs[i].mediaVolume = abs(clamped - 1) < 0.001 ? nil : clamped
    }

}

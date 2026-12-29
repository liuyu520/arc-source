import AppKit
import ArcReplicaCore
import Combine
import CryptoKit
import WebKit

@MainActor final class BrowserStore: ObservableObject {
    @Published var state: BrowserState {
        didSet {
            if state.currentSpaceID != oldValue.currentSpaceID {
                splitLeadingTabID = nil
            } else if state.secondaryTabID != oldValue.secondaryTabID {
                let oldPrimary = oldValue.selectedTabs[oldValue.currentSpaceID.uuidString]
                let swapped =
                    state.secondaryTabID != nil && state.secondaryTabID == oldPrimary
                    && state.selectedTabs[state.currentSpaceID.uuidString] == oldValue.secondaryTabID
                splitLeadingTabID = swapped ? splitLeadingTabID ?? oldPrimary : nil
            }
            if state.currentSpaceID != oldValue.currentSpaceID || state.selectedTabs != oldValue.selectedTabs
            {
                credentialPicker = nil
                if state.currentSpaceID != oldValue.currentSpaceID
                    || state.selectedTabs[state.currentSpaceID.uuidString] != oldValue.selectedTabs[oldValue.currentSpaceID.uuidString]
                {
                    pageFind.leavePage()
                }
            }
            if state.usesGlobalLittleArcShortcut != oldValue.usesGlobalLittleArcShortcut {
                onLittleShortcutChanged?()
            }
            let tabsChanged = state.tabs != oldValue.tabs
            if tabsChanged {
                if urlIndex?.updateMetadata(from: state.tabs) == false { urlIndex = nil }
                paletteTabMatches = nil
            }
            let structureChanged =
                state.spaces != oldValue.spaces || state.profiles != oldValue.profiles
                || state.folders != oldValue.folders || state.splitGroups != oldValue.splitGroups
            if tabsChanged || structureChanged { identities = nil }
            let visitsChanged = tabsChanged && !state.tabs.elementsEqual(oldValue.tabs) {
                $0.id == $1.id && $0.lastUsedAt == $1.lastUsedAt
            }
            if visitsChanged || state.selectedTabs != oldValue.selectedTabs
                || state.currentSpaceID != oldValue.currentSpaceID || state.secondaryTabID != oldValue.secondaryTabID
                || state.activeSplitGroupID != oldValue.activeSplitGroupID || state.splitGroups != oldValue.splitGroups
            {
                cachedVisits = nil
                if !evictedTabIDs.isEmpty {
                    evictedTabIDs = evictedTabIDs.filter { readIndex.tabs[$0] != nil }
                }
                requestVisitScan()
            } else if state.pageActivityTiming != oldValue.pageActivityTiming {
                requestVisitScan()
            }
            if tabsChanged || structureChanged || state.currentSpaceID != oldValue.currentSpaceID {
                travelMatches = nil
            }
            let sidebarChanged =
                structureChanged || state.arcItems != oldValue.arcItems
                || (tabsChanged && !BrowserSidebarIndex.sameTabPositions(state.tabs, oldValue.tabs))
            if sidebarChanged { sidebarIndex = nil }
            if sidebarChanged || state.tabStyleRules != oldValue.tabStyleRules { sidebarRevision &+= 1 }
            if state.staticResourceCacheRules != oldValue.staticResourceCacheRules {
                applyStaticResourceCacheRules()
            }
            if historyIndex != nil && state.history != oldValue.history { historyIndex = nil }
            if state.profiles != oldValue.profiles {
                let changedIsolation = Set(state.profiles.compactMap { profile -> UUID? in
                    guard let old = oldValue.profiles.first(where: { $0.id == profile.id }),
                        old.effectiveSpaceCookieSites != profile.effectiveSpaceCookieSites else { return nil }
                    return profile.id
                })
                if !changedIsolation.isEmpty {
                    let pages = Array(controllers.values) + transientControllers.values.compactMap(\.value)
                    for case let page as WebController in pages where changedIsolation.contains(page.profileID) {
                        page.synchronizeWebsiteSpace(rulesChanged: true)
                    }
                    refreshExtensionTabs()
                }
                for (id, lifetime) in cookieLifetimes { lifetime.configure(loginSites(id)) }
                let enabled = Set(state.profiles.filter { $0.blocksAdsAndTrackers == true }.map(\.id))
                let previous = Set(oldValue.profiles.filter { $0.blocksAdsAndTrackers == true }.map(\.id))
                let changed = enabled.symmetricDifference(previous)
                if !changed.isEmpty { applyContentRules(for: changed) }
            }
            if !archiveUndos.isEmpty && state.profiles != oldValue.profiles {
                for id in archiveUndos.keys where !state.profiles.contains(where: { $0.id == id }) {
                    archiveUndos.removeValue(forKey: id)
                }
            }
            if !pendingCredentialSaves.isEmpty && state.tabs != oldValue.tabs {
                for pending in pendingCredentialSaves.values
                where transientControllers[pending.pageID]?.value == nil {
                    let tab = readIndex.tabs[pending.pageID]
                    if tab?.profileID != pending.profileID || tab?.suspended != false {
                        dismissCredentialSave(pending)
                    }
                }
            }
            if extensionHostStorage != nil,
                state.currentSpaceID != oldValue.currentSpaceID || state.selectedTabs != oldValue.selectedTabs
                    || state.tabs != oldValue.tabs
            {
                refreshExtensionTabs()
            }
            // A hover target that just became the selected page, the other split
            // pane, or a member of the open split group is no longer a preview.
            if let previewID = sidebarPreviewTabID, contentAlreadyShows(previewID) {
                sidebarPreviewTabID = nil
            }
        }
    }
    private(set) var splitLeadingTabID: UUID?
    private var urlIndex: TabURLIndex?
    private var paletteTabMatches: (query: String, excluding: UUID?, locale: Locale, tabs: [BrowserTab])?
    private var identities: BrowserStateIndex?
    private var sidebarIndex: BrowserSidebarIndex?
    private(set) var sidebarRevision: UInt64 = 0
    private var historyIndex: HistorySearchIndex?
    @Published var palette: PaletteMode? {
        // A folder chosen for the next new tab only lasts while that palette is up.
        didSet { if palette == nil { newTabFolderID = nil } }
    }
    @Published var library: LibraryPage?
    @Published var iconPicker: SidebarIconRequest?
    @Published var websiteAutomation: WebsiteAutomationTarget?
    @Published var websiteRuns: [WebsiteRun] = []
    @Published var websiteRecording: WebsiteRecording?
    var websiteLaunch: WebsiteLaunch?
    var websiteLaunchTask: Task<Void, Never>?
    @Published var tools: BrowserTools?
    @Published var cookieEditor: CookieEditorTarget?
    @Published var peek: PeekRequest?
    @Published var message: String?
    /// Stage currently being imported, driven by `runOfflineImport`. It is published so the
    /// first-run dialog can show movement while hundreds of megabytes are copied.
    @Published private(set) var offlineImportStage: ArcOfflineImport.Stage?
    @Published private(set) var archiveUndos: [UUID: ArchiveIntervalUndo] = [:]
    @Published var engineRevision = 0
    /// Tabs audibly playing right now, keyed by tab. Kept out of `BrowserState` so a restored
    /// session never claims audio until the page actually reports it.
    @Published private(set) var playingTabIDs: Set<UUID> = []
    @Published var miniPlayerVisible = false
    @Published var trayVisible = false
    @Published var sidebarPreviewTabID: UUID?
    @Published var pageSummary: PageSummary?
    @Published var annotation: SnapshotAnnotation?
    @Published var volumeTabID: UUID?
    let contentRules = ContentRuleCenter()
    /// 「资源缓存」: 规则来自 `state.staticResourceCacheRules`, 缓存目录由所有页面共用。
    let staticResourceCache = StaticResourceCache()
    var sidebarPreviewTask: Task<Void, Never>?
    let sidebarTabActivated = PassthroughSubject<Void, Never>()
    /// Dwell-select for a tagged tab: resting the pointer on the row acts like the click.
    var taggedHoverSelectTask: Task<Void, Never>?
    /// Space icon under the pointer. It becomes the current space only after the dwell.
    var hoveredSpaceButtonID: UUID?
    var spaceHoverSwitchTask: Task<Void, Never>?
    var spaceStripLeaveTask: Task<Void, Never>?
    var spaceStripPointerInside = false
    /// The next centering pass should keep a dwell-switched icon under the pointer.
    var spaceSwitchSkipsCentering = false
    /// Icon that must be left and re-entered before another dwell can arm.
    var spaceHoverBlockedID: UUID?
    /// Menus, including the one on a space icon, are tracking. Nested menus count.
    var menuTrackingCount = 0
    lazy var pageFind = PageFind(store: self)
    @Published var showFind = false {
        didSet { if oldValue && !showFind { pageFind.endSession() } }
    }
    @Published var pageQR: PageQRRequest?
    @Published private(set) var pendingCredentialSaves: [UUID: PendingCredentialSave] = [:]
    @Published var credentialPicker: CredentialPickerRequest?
    var downloads: [String] {
        (state.downloadRecords ?? []).filter { $0.status == .completed }.compactMap(\.destination)
    }
    @Published var arcFollowIssue: String?
    @Published private(set) var arcFollowCheckResult: String?
    @Published var cloudStatus: String?
    @Published var cloudConflict: CloudSyncEnvelope?
    // Key routing reads this flag directly. A focus change alone does not redraw the sidebar.
    var sidebarKeyboard = false
    /// 「已标记 N」 beside a section heading: on, the sidebar lists only tagged rows. It belongs to
    /// the sidebar, so it is not saved with the session.
    @Published var sidebarTagFilter = false
    /// The last settings change that can still be taken back, and what Settings shows for it.
    @Published var settingsUndo: SettingsUndo?
    var settingsUndoTask: Task<Void, Never>?
    /// The sidebar row the arrow keys rest on. Only the rows observe it, not the whole window.
    let sidebarFocus = SidebarFocus()
    struct RemovedPin {
        let tab: BrowserTab
        let index: Int
        let next: UUID?
        let previous: UUID?
    }
    @Published private(set) var removedPin: RemovedPin?

    func removeSidebarTab(_ id: UUID) {
        guard let i = state.tabs.firstIndex(where: { $0.id == id }) else { return }
        let tabs = state.tabs
        let undo = RemovedPin(
            tab: tabs[i], index: i, next: tabs.indices.contains(i + 1) ? tabs[i + 1].id : nil,
            previous: i > 0 ? tabs[i - 1].id : nil)
        guard change({ $0.remove(id) }) else { return }
        if undo.tab.location != .today && undo.tab.splitGroupID == nil { removedPin = undo }
    }

    func dismissRemovedPin() { removedPin = nil }

    func undoRemovedPin() {
        guard let undo = removedPin else { return }
        if change({ state in
            guard state.tab(undo.tab.id) == nil,
                state.spaces.contains(where: {
                    $0.id == undo.tab.spaceID && $0.profileID == undo.tab.profileID
                })
            else { return }
            var tab = undo.tab
            if let folder = tab.folderID,
                !state.folders.contains(where: { $0.id == folder && $0.spaceID == tab.spaceID })
            {
                tab.folderID = nil
            }
            let next = undo.next.flatMap { id in state.tabs.firstIndex { $0.id == id } }
            let previous = undo.previous.flatMap { id in state.tabs.firstIndex { $0.id == id } }
            state.tabs.insert(tab, at: next ?? previous.map { $0 + 1 } ?? min(undo.index, state.tabs.count))
        }) {
            removedPin = nil
            if let tab = tab(undo.tab.id), tab.isKeptActive { preloadPages([tab]) }
        }
    }

    @Published var typeTravelQuery = ""
    @Published var typeTravelIndex = 0
    private var travelMatches: (query: String, locale: Locale, matches: [TypeTravelMatch])?
    var openInLittleArc: ((URLRequest, UUID, UUID) -> Void)?
    var archiveIdleLittleArcs: ((Date) -> Void)?
    @Published var littleArcShortcutWarning: String?
    let engine: BrowserEngine
    let repository: StateRepository
    let passkeyAccess = BrowserPasskeyAccess()
    private(set) var integrationVaultService: String?
    let credentials: CredentialStore
    var onCommandsChanged: (() -> Void)?
    var onLittleShortcutChanged: (() -> Void)?
    var commandHost = BrowserCommandHost()
    private let persistence: SessionPersistence
    private let configurationReader: ArcConfigurationReader
    private var followTask: Task<Void, Never>? {
        willSet { objectWillChange.send() }
    }
    var isReadingArcConfiguration: Bool { followTask != nil }
    @Published private(set) var isApplyingConfiguration = false
    @Published private(set) var isShuttingDown = false
    @Published private(set) var isDisposed = false
    private var writeEnabled = true
    private var configurationGeneration = 0
    private var exitSnapshotSealed = false
    weak var workspaceWindow: NSWindow?
    var controllers: [UUID: BrowserSession] = [:]
    private(set) var evictedTabIDs = Set<UUID>()
    final class WeakController {
        weak var value: BrowserSession?
        init(_ value: BrowserSession) { self.value = value }
    }
    var transientControllers: [UUID: WeakController] = [:]
    lazy var downloadCoordinator = DownloadCoordinator(store: self)
    private var extensionHostStorage: AnyObject?

    @available(macOS 15.4, *)
    var webExtensions: WebExtensionHost {
        if let host = extensionHostStorage as? WebExtensionHost { return host }
        let host = WebExtensionHost(store: self)
        extensionHostStorage = host
        return host
    }

    @available(macOS 15.4, *)
    func extensionPage(for id: UUID?) -> WebController? {
        guard let id else { return nil }
        return controllers[id] as? WebController
    }

    func refreshExtensionTabs() {
        if #available(macOS 15.4, *) {
            (extensionHostStorage as? WebExtensionHost)?.refreshTabs()
        }
    }

    /// Does not create the extension host. Only an already loaded profile can claim the key.
    func performExtensionShortcut(_ event: NSEvent) -> Bool {
        guard #available(macOS 15.4, *) else { return false }
        return (extensionHostStorage as? WebExtensionHost)?.performShortcut(event) ?? false
    }
    private var dataStores: [UUID: WKWebsiteDataStore] = [:]
    private struct WebsiteSpaceKey: Hashable {
        let profile: UUID
        let space: UUID

        // WebKit keeps named stores after a Space disappears from the sidebar.
        static func ownerKey(_ identifier: UUID) -> String {
            "ArcReplica.WebsiteStoreOwner." + identifier.uuidString
        }

        var dataStoreID: UUID {
            let namespace = "arc-replica:space-website:v1:\(profile.uuidString):\(space.uuidString)"
            let digest = Array(SHA256.hash(data: Data(namespace.utf8)).prefix(16))
            return UUID(
                uuid: (
                    digest[0], digest[1], digest[2], digest[3], digest[4], digest[5], digest[6], digest[7],
                    digest[8], digest[9], digest[10], digest[11], digest[12], digest[13], digest[14],
                    digest[15]
                ))
        }
    }
    private var isolatedWebsiteStores: [WebsiteSpaceKey: WKWebsiteDataStore] = [:]
    private let testIsolatedWebsite: URL?
    private let primaryDataStore: ((UUID) -> WKWebsiteDataStore)?
    private let cookieDomains: Set<String>
    private var cookieLifetimes: [UUID: ProfileCookieLifetime] = [:]
    private var timer: Timer?
    private var backgroundLoadTask: Task<Void, Never>?
    /// When the app left the foreground. Warm web views are dropped only after this stays set.
    private var inactiveSince: Date?
    private var inactiveTrimTask: Task<Void, Never>?
    private var cachedVisits: PageVisitIndex?
    private var visitScanPending = false
    private var visitWakeup: Task<Void, Never>?
    private var nextVisitDeadline: Date?
    private var activityObservers: [NSObjectProtocol] = []
    /// Pop from the end so an explicit Keep Active request can go first.
    private var pendingPreloads: [UUID] = []
    private var preloadTimeouts: [UUID: Task<Void, Never>] = [:]
    private var drainingPreloads = false
    private static let preloadLimit = 3
    private var schedulesBackgroundLoads: Bool {
        !CommandLine.arguments.contains { $0.hasPrefix("--") && $0.hasSuffix("-test") }
    }
    static let arcFollowIntervalMinutes = 5
    private(set) var followTimer: Timer?
    private var cloudTimer: Timer?
    private var typeTravelTimer: Timer?
    private var applyingCloud = false
    private var cloudDirectory: URL?

    init(
        file: URL? = nil, engine: BrowserEngine? = nil,
        configurationReader: ArcConfigurationReader = .shared,
        primaryDataStore: ((UUID) -> WKWebsiteDataStore)? = nil,
        cookieDomains: Set<String>? = nil
    ) {
        self.primaryDataStore = primaryDataStore
        testIsolatedWebsite =
            WebExtensionUIRunner.fixture
            ?? CookieLifetimeCheck.fixture.flatMap {
                CommandLine.arguments.contains("space-isolation") ? $0 : nil
            }
        self.engine = engine ?? WebKitBrowserEngine()
        self.configurationReader = configurationReader
        let env = ProcessInfo.processInfo.environment
        // Other app diagnostics can reference real imported profile IDs. Never renew their cookies.
        let diagnostic =
            env["ARC_REPLICA_STATE"] != nil
            && CommandLine.arguments.contains {
                $0.hasPrefix("--") && $0.hasSuffix("-test")
            }
        self.cookieDomains = cookieDomains ?? (diagnostic ? [] : ProfileCookieLifetime.loginDomains)
        let path =
            file ?? env["ARC_REPLICA_STATE"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ArcReplica/session.json")
        repository = StateRepository(file: path)
        persistence = SessionPersistence(file: path)
        // The vault sits beside the session, but its key stays in the keychain.
        let vaultFile = path.deletingLastPathComponent().appendingPathComponent("vault.arcvault")
        if env["ARC_REPLICA_STATE"] != nil, CommandLine.arguments.contains("--integration-test") {
            let service = "ArcReplica.IntegrationVault." + UUID().uuidString
            integrationVaultService = service
            credentials = CredentialStore(vault: CredentialVault(file: vaultFile, keychainService: service))
        } else {
            credentials = CredentialStore(vault: CredentialVault(file: vaultFile))
        }
        do {
            let loaded = try repository.load()
            let customState = file != nil || env["ARC_REPLICA_STATE"] != nil
            if !customState, loaded?.arcImport == nil,
                ArcSourceLocator.hasSidebar(ArcConfigurationImporter.defaultDirectory)
            {
                let imported = try ArcConfigurationImporter.read()
                let check = try ArcConfigurationVerifier.verify(imported.state)
                guard check.failed == 0 else { throw StateError.invalid("Arc 配置一致性核对未通过，已保留现有会话。") }
                if let loaded {
                    try repository.saveSnapshot(loaded, reason: "before-arc-import")
                }
                state = try ArcConfigurationPolicy.prepareImport(imported.state, preserving: loaded)
                try repository.save(state)
            } else {
                state = loaded ?? .fresh()
            }
            let migrated = ArcConfigurationPolicy.migrate(state)
            if migrated != state {
                if !customState, state.arcFollow?.enabled == true {
                    try repository.saveSnapshot(state, reason: "before-independent-mode")
                }
                state = migrated
                try repository.save(state)
            }
            if repository.recoveredFromBackup { message = "已从上次有效的备份恢复会话。" }
        } catch {
            state = .fresh()
            writeEnabled = false
            message = error.localizedDescription
        }
        if state.downloadRecords != nil {
            for i in state.downloadRecords!.indices
            where [.running, .pausing].contains(state.downloadRecords![i].status) {
                state.downloadRecords![i].status = .interrupted
            }
        }
        change { $0.autoArchive() }
        if file == nil, env["ARC_REPLICA_STATE"] == nil {
            startArcFollowTimer()
            resumeCloudSync()
        }
        startArchiveTimer()
        startPageActivityWatch()
        startStrainWatch()
        if schedulesBackgroundLoads { scheduleBackgroundLoads() }
    }

    private var memoryPressure: DispatchSourceMemoryPressure?
    private var memoryStrain: SystemStrain = .calm
    var systemStrain: SystemStrain = .calm {
        didSet {
            guard systemStrain != oldValue else { return }
            reapplyPageActivity()
            trimControllers()
            drainPreloads()
        }
    }

    /// Web content and GPU time continue after the user switches to another app, because
    /// WebKit only slows a page it believes is hidden or occluded. Recompute that for every
    /// live page, and once the app has stayed away, drop the warm cache.
    private func startPageActivityWatch() {
        guard activityObservers.isEmpty else { return }
        let names: [Notification.Name] = [
            NSApplication.didBecomeActiveNotification,
            NSApplication.didResignActiveNotification,
            NSWindow.didChangeOcclusionStateNotification,
            NSWindow.didMiniaturizeNotification,
            NSWindow.didDeminiaturizeNotification,
        ]
        for name in names {
            activityObservers.append(
                NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
                    [weak self] _ in
                    Task { @MainActor in self?.noteApplicationActivity() }
                })
        }
        // Delivered on the posting thread. A menu's tracking loop does not reliably
        // run a later MainActor task, so the dwell has to be cancelled here.
        activityObservers.append(menuTrackingObserver(NSMenu.didBeginTrackingNotification, tracking: true))
        activityObservers.append(menuTrackingObserver(NSMenu.didEndTrackingNotification, tracking: false))
    }

    private func menuTrackingObserver(_ name: Notification.Name, tracking: Bool) -> NSObjectProtocol {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
            guard Thread.isMainThread else { return }
            MainActor.assumeIsolated { self?.noteMenuTracking(tracking) }
        }
    }

    private func noteMenuTracking(_ tracking: Bool) {
        if tracking {
            menuTrackingCount += 1
            spaceHoverSwitchTask?.cancel()
            sidebarPreviewTask?.cancel()
            taggedHoverSelectTask?.cancel()
            if let hoveredSpaceButtonID { spaceHoverBlockedID = hoveredSpaceButtonID }
            if sidebarPreviewTabID != nil { sidebarPreviewTabID = nil }
        } else {
            menuTrackingCount = max(0, menuTrackingCount - 1)
        }
    }

    private var idleWarmLimit: Int {
        let idle = inactiveSince.map { Date().timeIntervalSince($0) >= 20 } ?? false
        return PageActivityPolicy.warmLimit(strain: systemStrain, idle: idle)
    }

    private var pageVisits: PageVisitIndex {
        if let cachedVisits { return cachedVisits }
        let windowVisible = (cachedActiveController as? WebController)?.isWindowOnScreen ?? true
        let foreground = NSApp.isActive && windowVisible ? state.presentedTabIDs : []
        let index = PageVisitIndex(tabs: state.tabs, foreground: foreground)
        cachedVisits = index
        return index
    }

    func visitBudget(for id: UUID) -> VisitBudget {
        pageVisits.budget(for: id, strain: systemStrain, timing: state.pageActivityTiming)
    }

    /// Collapse a burst of navigation, selection and visibility changes into one pass.
    func requestVisitScan() {
        guard !visitScanPending, !isDisposed else { return }
        visitScanPending = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.visitScanPending = false
            self.scanVisits()
        }
    }

    private func scanVisits() {
        guard !isDisposed else { return }
        let now = Date()
        let grace = (state.pageActivityTiming ?? .standard).boundaryGrace
        var earliest: Date?
        var expired = false
        for case let page as WebController in controllers.values {
            guard let previous = page.trackedVisitAge, let tab = tab(page.id) else { continue }
            let budget = visitBudget(for: page.id)
            let age = PageActivityPolicy.visitAge(lastUsedAt: tab.lastUsedAt, now: now, budget: budget)
            if previous != age {
                page.applyPageActivity(applicationActive: NSApp.isActive)
                if age == .expired { expired = true }
            }
            if let delay = PageActivityPolicy.timeUntilNextStage(
                since: tab.lastUsedAt, now: now, budget: budget, boundaryGrace: grace)
            {
                let date = now.addingTimeInterval(max(0.01, delay))
                earliest = min(earliest ?? date, date)
            }
        }
        if expired { trimControllers() }
        guard nextVisitDeadline != earliest else { return }
        visitWakeup?.cancel()
        nextVisitDeadline = earliest
        guard let earliest else { return }
        visitWakeup = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(max(0, earliest.timeIntervalSinceNow)))
            guard !Task.isCancelled, let self else { return }
            self.nextVisitDeadline = nil
            self.scanVisits()
        }
    }

    private func noteApplicationActivity() {
        guard !isDisposed else { return }
        cachedVisits = nil
        if NSApp.isActive {
            inactiveSince = nil
            inactiveTrimTask?.cancel()
            inactiveTrimTask = nil
        } else if inactiveSince == nil {
            inactiveSince = Date()
            let leftAt = Date()
            change { state in
                for id in state.presentedTabIDs {
                    if let i = state.tabs.firstIndex(where: { $0.id == id }) {
                        state.tabs[i].lastUsedAt = leftAt
                    }
                }
            }
            inactiveTrimTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(20))
                guard !Task.isCancelled, let self, !NSApp.isActive else { return }
                self.trimControllers()
            }
        }
        reapplyPageActivity()
    }

    /// Memory warning and serious heat shorten every parked page. Critical pressure
    /// keeps only the page just left for a short while. Clearing the pressure
    /// restores whatever the visit clock still allows.
    private func startStrainWatch() {
        guard memoryPressure == nil else { return }
        let source = DispatchSource.makeMemoryPressureSource(
            eventMask: [.normal, .warning, .critical], queue: .main)
        source.setEventHandler { [weak self] in
            let event = source.data
            let next: SystemStrain =
                event.contains(.critical) ? .critical : event.contains(.warning) ? .strained : .calm
            Task { @MainActor in self?.noteMemoryStrain(next) }
        }
        memoryPressure = source
        source.activate()
        noteSystemStrain()
        activityObservers.append(
            NotificationCenter.default.addObserver(
                forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.noteSystemStrain() }
            })
    }

    private func noteMemoryStrain(_ next: SystemStrain) {
        guard memoryStrain != next else { return }
        memoryStrain = next
        noteSystemStrain()
    }

    private func noteSystemStrain() {
        let thermal: SystemStrain
        switch ProcessInfo.processInfo.thermalState {
        case .critical: thermal = .critical
        case .serious: thermal = .strained
        default: thermal = .calm
        }
        systemStrain = max(memoryStrain, thermal)
    }

    private func reapplyPageActivity() {
        requestVisitScan()
        let active = NSApp.isActive
        for controller in controllers.values {
            (controller as? WebController)?.applyPageActivity(applicationActive: active)
        }
        for controller in transientControllers.values.compactMap(\.value) {
            (controller as? WebController)?.applyPageActivity(applicationActive: active)
        }
    }

    private func startArchiveTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.change { state in
                    // A backgrounded page must age. Refreshing its visit while the
                    // app is inactive would keep it active forever.
                    if NSApp.isActive {
                        let visible = state.presentedTabIDs
                        for id in visible {
                            if let i = state.tabs.firstIndex(where: { $0.id == id }) {
                                state.tabs[i].lastUsedAt = Date()
                            }
                        }
                    }
                    state.autoArchive()
                }
                self.archiveIdleLittleArcs?(Date())
                self.trimControllers()
            }
        }
    }

    @discardableResult func change(_ action: (inout BrowserState) -> Void) -> Bool {
        guard !isApplyingConfiguration, !isShuttingDown, !isDisposed else { return false }
        // Taken before trim detaches the outgoing page and leaves only the space color.
        let pane = mountedSinglePaneHost()
        let previousSelection = state.selectedTab?.id
        var next = state
        action(&next)
        guard next != state else { return true }
        let residencyChanged = next.residentWebsites != state.residentWebsites
        if !applyingCloud { next.advanceCloudRevision(from: state) }
        do {
            if next.archive.count > 1000, next.archive.count > state.archive.count,
                let newest = next.archive.first, newest.fromLittleArc == true || state.tab(newest.tab.id) != nil
            {
                let previous = Set(state.archive.map(\.id))
                let added = next.archive.prefix { !previous.contains($0.id) }.count
                let retained = max(1000, added)
                let overflow = next.archive.dropFirst(retained)
                let protected = overflow.filter { entry in
                    archiveUndos.values.contains { $0.contains(archiveID: entry.id) }
                }
                if protected.count < overflow.count {
                    try repository.saveSnapshot(state, reason: "before-archive-rollover")
                    next.archive = Array(next.archive.prefix(retained)) + protected
                }
            }
            try next.validate()
            state = next
            scheduleSave()
            trimControllers()
            // Adding or removing an address has to thaw a page that was already resting,
            // or let the visit clock take over again. Other edits keep their own path.
            if residencyChanged { reapplyPageActivity() }
            presentSelectionIfNeeded(in: pane, previous: previousSelection)
            return true
        } catch {
            message = "操作未保存：\(error.localizedDescription)"
            return false
        }
    }
    @discardableResult func applyArchiveInterval(_ hours: Double?, profileID: UUID, now: Date = Date())
        -> Bool
    {
        let before = state
        guard let profile = before.profiles.first(where: { $0.id == profileID }) else { return false }
        guard profile.archiveHoursOverride != hours else { return true }
        let ids = Set(before.archiveIntervalCandidates(hours, profileID: profileID, now: now).map(\.id))
        guard
            change({
                $0.setArchiveAfterHours(hours, for: profileID)
                $0.archiveTabs(ids, automatic: true, now: now)
            })
        else { return false }
        archiveUndos[profileID] =
            ids.isEmpty
            ? nil
            : ArchiveIntervalUndo(
                before: before, after: state, profileID: profileID, ids: ids)
        return true
    }

    func undoArchiveInterval(for profileID: UUID) {
        guard let undo = archiveUndos[profileID], change({ undo.undo(in: &$0) }) else { return }
        archiveUndos.removeValue(forKey: profileID)
    }

    func scheduleSave() {
        guard writeEnabled, !isShuttingDown else { return }
        persistence.schedule(state) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                if case .failure(let error) = result {
                    self.message = "会话保存失败：\(error.localizedDescription)"
                    return
                }
                self.pushCloudIfNeeded()
            }
        }
    }

    @discardableResult func saveNow() async -> Bool {
        guard writeEnabled else { return true }
        do {
            try await persistence.flush(state)
            return true
        } catch {
            message = "会话保存失败：\(error.localizedDescription)"
            return false
        }
    }

    typealias CookieTimeoutDecision = (@escaping () -> Void, @escaping () -> Void) -> Void

    private func finishCookieRenewal(
        onTimeout: CookieTimeoutDecision?, completion: @escaping @MainActor @Sendable (Bool) -> Void
    ) {
        ProfileCookieLifetime.flush(Array(cookieLifetimes.values)) { ready in
            guard !ready, let onTimeout else {
                completion(true)
                return
            }
            onTimeout(
                { self.finishCookieRenewal(onTimeout: onTimeout, completion: completion) },
                { completion(true) })
        }
    }

    func prepareForTermination(
        littleArcs: [BrowserTab] = [], onCookieTimeout: CookieTimeoutDecision? = nil,
        completion: @escaping @MainActor @Sendable (Bool) -> Void
    ) {
        isShuttingDown = true
        cancelBackgroundLoads()
        exitSnapshotSealed = false
        // Import/snapshot work may finish, but its stale continuation must not apply after quit.
        invalidateConfigurationWork()
        timer?.invalidate()
        timer = nil
        followTimer?.invalidate()
        followTimer = nil
        let deliver: @Sendable (Result<Void, Error>) -> Void = { [weak self] result in
            RunLoop.main.perform(inModes: [.common, .default, .modalPanel, .eventTracking]) {
                MainActor.assumeIsolated {
                    guard let self else {
                        completion(true)
                        return
                    }
                    if case .failure(let error) = result {
                        self.message = "会话保存失败：\(error.localizedDescription)"
                        self.isShuttingDown = false
                        self.startArchiveTimer()
                        self.startArcFollowTimer()
                        completion(false)
                    } else {
                        self.finishCookieRenewal(onTimeout: onCookieTimeout, completion: completion)
                    }
                }
            }
        }
        downloadCoordinator.quiesce { [weak self] in
            guard let self else {
                deliver(.success(()))
                return
            }
            self.exitSnapshotSealed = true
            // The resource cache writes its index in the background; keep what the session saved.
            self.staticResourceCache.flush()
            let finish: @Sendable (Result<Void, Error>) -> Void = { [credentials = self.credentials] result in
                guard case .success = result else {
                    deliver(result)
                    return
                }
                let usage = DispatchGroup()
                usage.enter()
                credentials.flushUses { usage.leave() }
                DispatchQueue.global(qos: .utility).async {
                    // Usage metadata may be retried during the session, but never holds up quit.
                    _ = usage.wait(timeout: .now() + .seconds(1))
                    deliver(result)
                }
            }
            // The final session snapshot is mandatory; opportunistic cookie renewal is not.
            if self.writeEnabled {
                // Closing the actual windows happens after the write succeeds. A cancelled quit
                // must leave both the open windows and the live archive unchanged.
                var snapshot = self.state
                for tab in littleArcs { snapshot.archiveLittleArc(tab, automatic: false) }
                self.persistence.flush(snapshot, completion: finish)
            } else {
                finish(.success(()))
            }
        }
    }

    func cancelTermination() {
        isShuttingDown = false
        exitSnapshotSealed = false
        startArchiveTimer()
        startArcFollowTimer()
    }

    deinit {
        visitWakeup?.cancel()
        timer?.invalidate()
        followTimer?.invalidate()
        followTask?.cancel()
    }

    func recordDownload(_ record: DownloadRecord) {
        guard !isShuttingDown || !exitSnapshotSealed else { return }
        // Transfer state can finish while shutdown is waiting for cancellation.
        var next = state
        if next.downloadRecords == nil { next.downloadRecords = [] }
        if let index = next.downloadRecords?.firstIndex(where: { $0.id == record.id }) {
            next.downloadRecords![index] = record
        } else {
            next.downloadRecords!.insert(record, at: 0)
        }
        do {
            try next.validate()
            state = next
            if !isShuttingDown { scheduleSave() }
        } catch { message = "下载记录保存失败：\(error.localizedDescription)" }
    }

    lazy var favicons = FaviconRepository(
        cacheDirectory: repository.file.deletingLastPathComponent().appendingPathComponent("Icons"),
        chromiumDirectory: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ArcReplica/Chromium/User Data"))
    let faviconUpdates = PassthroughSubject<FaviconRepository.Change, Never>()

    func faviconScope(profileID: UUID, spaceID: UUID?) -> UUID {
        spaceID.map { WebsiteSpaceKey(profile: profileID, space: $0).dataStoreID } ?? profileID
    }
    func historyEntries(query: String, limit: Int = 200, excluding urls: Set<String>? = nil) -> [HistoryEntry]
    {
        if urls != nil && query.isEmpty { return [] }
        if historyIndex == nil { historyIndex = HistorySearchIndex(state.history) }
        return historyIndex!.search(
            profileID: state.currentSpace.profileID, query: query, limit: limit, excluding: urls)
    }

    func paletteTabs(matching query: String, excluding id: UUID?) -> [BrowserTab] {
        if query.isEmpty { return Array(state.tabs.lazy.filter { $0.id != id }.prefix(5)) }
        let locale = Locale.current
        if let cached = paletteTabMatches, cached.query == query, cached.excluding == id,
            cached.locale == locale
        {
            return cached.tabs
        }
        var matches: [BrowserTab] = []
        for tab in state.tabs where tab.id != id {
            guard (tab.title + " " + tab.url).localizedCaseInsensitiveContains(query) else { continue }
            matches.append(tab)
            if matches.count == 5 { break }
        }
        paletteTabMatches = (query, id, locale, matches)
        return matches
    }

    var readIndex: BrowserStateIndex {
        if let identities { return identities }
        let result = BrowserStateIndex(state)
        identities = result
        return result
    }
    func tab(_ id: UUID) -> BrowserTab? { readIndex.tabs[id] }
    var visibleTabs: [BrowserTab] { readIndex.visibleTabs(in: state.currentSpaceID) }
    var selectedTab: BrowserTab? {
        guard let id = state.selectedTabs[state.currentSpaceID.uuidString],
            readIndex.isVisible(id, in: state.currentSpaceID)
        else { return nil }
        return tab(id)
    }
    var secondaryTab: BrowserTab? {
        guard let id = state.secondaryTabID, id != selectedTab?.id,
            readIndex.isVisible(id, in: state.currentSpaceID)
        else { return nil }
        return tab(id)
    }
    func sidebarEntries(parentID: UUID? = nil, location: TabLocation = .pinned) -> [SidebarEntry] {
        if sidebarIndex == nil { sidebarIndex = BrowserSidebarIndex(state, identities: readIndex) }
        return sidebarIndex!.entries(in: state.currentSpaceID, parentID: parentID, location: location)
    }

    func blocksContent(for profile: UUID) -> Bool {
        readIndex.profiles[profile]?.blocksAdsAndTrackers == true
    }

    func dataStore(_ profileID: UUID) -> WKWebsiteDataStore {
        if let store = dataStores[profileID] { return store }
        // Preserve the current profile-to-store mapping and existing website data.
        // Choosing the default store does not grant access to system credentials.
        let store =
            profileID == state.profiles.first?.id
            ? (primaryDataStore?(profileID)
                ?? (integrationVaultService == nil ? .default() : .nonPersistent()))
            : WKWebsiteDataStore(forIdentifier: profileID)
        dataStores[profileID] = store
        if !cookieDomains.isEmpty {
            cookieLifetimes[profileID] = ProfileCookieLifetime(store: store, sites: loginSites(profileID))
        }
        return store
    }

    func isolatesWebsite(_ url: URL, profileID: UUID) -> Bool {
        guard engine is WebKitBrowserEngine else { return false }
        if let fixture = testIsolatedWebsite, url.scheme?.lowercased() == fixture.scheme?.lowercased(),
            ResidentWebsite.websiteHost(url) == ResidentWebsite.websiteHost(fixture), url.port == fixture.port
        {
            return true
        }
        return readIndex.profiles[profileID]?.effectiveSpaceCookieSites.contains { $0.matches(url) } == true
    }

    @discardableResult
    func setSpaceCookieSites(_ sites: [SpaceCookieSite], for profileID: UUID) -> Bool {
        guard let profile = readIndex.profiles[profileID] else { return false }
        guard change({ state in
            if let i = state.profiles.firstIndex(where: { $0.id == profileID }) {
                state.profiles[i].spaceCookieSites = sites
            }
        }) else { return false }
        offerSettingsUndo("已更新「\(profile.name)」的 Cookie 隔离站点") { state in
            if let i = state.profiles.firstIndex(where: { $0.id == profileID }),
                state.profiles[i].spaceCookieSites == sites
            {
                state.profiles[i].spaceCookieSites = profile.spaceCookieSites
            }
        }
        return true
    }

    func websiteSpace(for tab: BrowserTab) -> UUID {
        if tab.location == .favorite, state.currentSpace.profileID == tab.profileID {
            return state.currentSpaceID
        }
        return tab.spaceID
    }

    func websiteDataStore(profileID: UUID, spaceID: UUID) -> WKWebsiteDataStore {
        let key = WebsiteSpaceKey(profile: profileID, space: spaceID)
        if let existing = isolatedWebsiteStores[key] { return existing }
        if ArcReplicaApplication.checkingHeadlessRuntime {
            let result = WKWebsiteDataStore.nonPersistent()
            isolatedWebsiteStores[key] = result
            return result
        }
        let identifier = key.dataStoreID
        let result = WKWebsiteDataStore(forIdentifier: identifier)
        UserDefaults.standard.set(profileID.uuidString, forKey: WebsiteSpaceKey.ownerKey(identifier))
        isolatedWebsiteStores[key] = result
        return result
    }

    func clearWebsiteData(profileID: UUID, types: Set<String>, since: Date) async {
        let primary = dataStore(profileID)
        let remove = { await primary.removeData(ofTypes: types, modifiedSince: since) }
        if types.contains(WKWebsiteDataTypeCookies), let lifetime = cookieLifetimes[profileID] {
            await lifetime.whileRenewalPaused(remove)
        } else {
            await remove()
        }
        let existing = Set(await WKWebsiteDataStore.allDataStoreIdentifiers)
        var spaces = Set(state.spaces.filter { $0.profileID == profileID }.map(\.id))
        for entry in state.archive where entry.tab.profileID == profileID { spaces.insert(entry.tab.spaceID) }
        for record in state.downloadRecords ?? [] where record.profileID == profileID {
            if let space = record.isolatedWebsiteSpaceID { spaces.insert(space) }
        }
        for key in isolatedWebsiteStores.keys where key.profile == profileID { spaces.insert(key.space) }
        var cleared = Set<UUID>()
        for space in spaces {
            let key = WebsiteSpaceKey(profile: profileID, space: space)
            guard isolatedWebsiteStores[key] != nil || existing.contains(key.dataStoreID) else { continue }
            await websiteDataStore(profileID: profileID, spaceID: space).removeData(
                ofTypes: types, modifiedSince: since)
            cleared.insert(key.dataStoreID)
        }
        for id in existing.subtracting(cleared)
        where UserDefaults.standard.string(forKey: WebsiteSpaceKey.ownerKey(id)) == profileID.uuidString {
            await WKWebsiteDataStore(forIdentifier: id).removeData(ofTypes: types, modifiedSince: since)
        }
    }

    func cookieNavigation(_ profileID: UUID, tab: UUID, waitingFor url: URL?) {
        cookieLifetimes[profileID]?.navigation(tab, waitingFor: url)
    }

    func cookieMetrics(_ profileID: UUID) -> ProfileCookieLifetime.Metrics? {
        cookieLifetimes[profileID]?.metrics
    }

    func refreshLoginCookies(profileID: UUID, pageURL: URL?) {
        cookieLifetimes[profileID]?.pageDidFinish(at: pageURL)
    }

    /// nil in the profile uses the built-in sites; an explicit empty list disables renewal.
    func loginSites(_ profileID: UUID) -> [LoginCookieSite] {
        guard let profile = readIndex.profiles[profileID] else { return [] }
        return profile.loginCookieSites
            ?? cookieDomains
            .sorted().compactMap { LoginCookieSite($0, includesSubdomains: true) }
    }

    func setLoginSites(_ sites: [LoginCookieSite], for profileID: UUID) {
        change { state in
            if let i = state.profiles.firstIndex(where: { $0.id == profileID }) {
                state.profiles[i].loginCookieSites = sites
            }
        }
        // The state observer applies changes to the existing store (including imports).
    }

    /// Removes every cookie within the site's scope. Site preferences may be lost; server-side
    /// sessions are not revoked. Matches LoginCookieSite, not ProfileCookieLifetime receipts.
    func clearLoginSite(_ site: LoginCookieSite, for profileID: UUID) async {
        guard !isShuttingDown, !isDisposed, loginSites(profileID).contains(site) else { return }
        _ = dataStore(profileID)
        await cookieLifetimes[profileID]?.clear(site)
    }
    func controller(_ tab: BrowserTab) -> BrowserSession {
        if let existing = controllers[tab.id], existing.profileID == tab.profileID {
            (existing as? WebController)?.synchronizeWebsiteSpace()
            applyMuteState(existing, tab: tab)
            return existing
        }
        let profile = readIndex.profiles[tab.profileID]!
        let controller = engine.makeSession(id: tab.id, profile: profile, store: self, transient: false)
        register(controller, for: tab)
        controller.load(tab.url)
        return controller
    }
    private func register(_ controller: BrowserSession, for tab: BrowserTab) {
        evictedTabIDs.remove(tab.id)
        controllers[tab.id] = controller
        applyMuteState(controller, tab: tab)
        watchAudio(controller)
    }
    private func applyMuteState(_ controller: BrowserSession, tab: BrowserTab) {
        controller.muted = tab.isMuted
        controller.mediaVolume = tab.playbackVolume
    }
    /// Mirrors the session's audio indicator into `playingTabIDs` so the sidebar can redraw
    /// without observing every controller.
    private func watchAudio(_ controller: BrowserSession) {
        let id = controller.id
        controller.onAudioChanged = { [weak self] playing in
            guard let self else { return }
            if playing, !self.playingTabIDs.contains(id) {
                self.playingTabIDs.insert(id)
            } else if !playing, self.playingTabIDs.contains(id) {
                self.playingTabIDs.remove(id)
            }
        }
        controller.onDispose = { [weak self] in
            self?.playingTabIDs.remove(id)
            self?.finishPreload(id)
            self?.requestVisitScan()
        }
    }
    var cachedActiveController: BrowserSession? { selectedTab.flatMap { controllers[$0.id] } }
    var activeController: BrowserSession? { selectedTab.map { controller($0) } }
    /// Mute is a per-tab preference persisted with the session, matching the original
    /// `savedMuteStatus`. Applying it never creates a session for a tab that has none.
    @discardableResult func setMuted(_ muted: Bool, for id: UUID) -> Bool {
        guard tab(id) != nil else { return false }
        guard change({ $0.setMuted(muted, for: id) }) else { return false }
        if let controller = controllers[id] { controller.muted = muted }
        return true
    }
    @discardableResult func setVolume(_ volume: Double, for id: UUID) -> Bool {
        guard tab(id) != nil else { return false }
        guard change({ $0.setMediaVolume(volume, for: id) }) else { return false }
        if let controller = controllers[id], let tab = tab(id) { controller.mediaVolume = tab.playbackVolume }
        return true
    }
    struct SidebarReveal: Equatable {
        let row: UUID
        let request = UUID()
    }
    @Published private(set) var sidebarReveal: SidebarReveal?

    private func sidebarPath(for tab: BrowserTab) -> (row: UUID, folders: [TabFolder]) {
        let group = tab.splitGroupID.flatMap { readIndex.splitGroups[$0] }
        var parent = group == nil ? tab.folderID : group?.parentID
        var folders: [TabFolder] = []
        var seen = Set<UUID>()
        while let id = parent, seen.insert(id).inserted,
            let folder = readIndex.folders[id], folder.spaceID == tab.spaceID
        {
            folders.append(folder)
            parent = folder.parentID
        }
        return (group?.id ?? tab.id, folders.reversed())
    }

    func searchTabDetail(_ tab: BrowserTab, in spaceID: UUID? = nil) -> String {
        let destination =
            spaceID
            ?? (tab.location == .favorite && tab.profileID == state.currentSpace.profileID
                ? state.currentSpaceID : tab.spaceID)
        let space = readIndex.spaces[destination]?.title
        let path = ([space].compactMap { $0 } + sidebarPath(for: tab).folders.map(\.title)).joined(
            separator: " › ")
        let profile = readIndex.profiles[tab.profileID]?.name
        return [tab.displayHost, path, profile].compactMap { $0 }.filter { !$0.isEmpty }.joined(
            separator: " · ")
    }

    func revealSearchSelection(_ id: UUID) {
        guard let tab = tab(id), selectedTab?.id == id, tab.location != .favorite else { return }
        let path = sidebarPath(for: tab)
        let openPinned = tab.location == .pinned && state.currentSpace.pinnedSectionCollapsed == true
        if openPinned || path.folders.contains(where: \.collapsed) {
            let ancestors = Set(path.folders.map(\.id))
            guard
                change({ state in
                    if openPinned, let i = state.spaces.firstIndex(where: { $0.id == state.currentSpaceID }) {
                        state.spaces[i].pinnedSectionCollapsed = false
                    }
                    for i in state.folders.indices where ancestors.contains(state.folders[i].id) {
                        state.folders[i].collapsed = false
                    }
                })
            else { return }
        }
        sidebarReveal = SidebarReveal(row: path.row)
    }

    /// A sidebar click or tagged dwell can activate even the already selected row.
    func selectFromSidebar(_ id: UUID) {
        select(id)
        guard selectedTab?.id == id || state.activeSplitGroupID == id else { return }
        sidebarTabActivated.send()
    }

    func select(_ id: UUID) {
        // A dwell, a click, or a shortcut all land here; a pending tagged dwell is done.
        taggedHoverSelectTask?.cancel()
        taggedHoverSelectTask = nil
        // Captured before `change` can detach the outgoing page and leave the host empty.
        let pane = mountedSinglePaneHost()
        guard change({ $0.select(id) }), let tab = selectedTab else { return }
        // Same Space, another Space, and the first open of a tab share this mount.
        // SwiftUI's next update is too late: the host is already showing the space color.
        prepareSelectedPage()
        mountSelectedPage(in: pane)
        focusSelectedPage(tab.id)
    }

    func switchSpace(_ id: UUID) {
        let previous = state.currentSpaceID
        let pane = mountedSinglePaneHost()
        guard change({ $0.switchSpace(id) }), previous != state.currentSpaceID else { return }
        // The thumbnail belongs to the space just left. A click, a shortcut, and a
        // dwell all come through here.
        sidebarPreviewTask?.cancel()
        sidebarPreviewTask = nil
        taggedHoverSelectTask?.cancel()
        taggedHoverSelectTask = nil
        if sidebarPreviewTabID != nil { sidebarPreviewTabID = nil }
        prepareSelectedPage()
        mountSelectedPage(in: pane)
    }

    /// The window's single page host. Nil while a split is using more than one pane.
    private func mountedSinglePaneHost() -> WebPageHost? {
        guard state.activeSplitGroupID == nil, state.secondaryTabID == nil,
            let host = cachedActiveController?.renderView.superview as? WebPageHost, host.window != nil
        else { return nil }
        return host
    }

    /// After a state change, the visible host can be empty: close, archive, restore,
    /// and a Space switch all drop the old page inside `change` before SwiftUI runs.
    private var presentingSelection = false
    /// A popup is installed by its caller. Letting selection presentation build a second
    /// page and then remove it re-enters WebKit while `createWebViewWith` is still on the stack.
    private var installingPopup = false
    private func presentSelectionIfNeeded(in pane: WebPageHost?, previous: UUID?) {
        guard !installingPopup, !presentingSelection, let pane, pane.window != nil,
            state.secondaryTabID == nil, state.activeSplitGroupID == nil,
            let tab = selectedTab
        else { return }
        let hosted = controllers[tab.id]?.renderView.superview === pane
        if tab.id == previous, hosted { return }
        presentingSelection = true
        defer { presentingSelection = false }
        prepareSelectedPage()
        mountSelectedPage(in: pane)
    }

    /// Puts the selected WebKit page into a host that is already on screen.
    /// A later SwiftUI update calls `display` again; that call still unhides and unparks.
    private func mountSelectedPage(in pane: WebPageHost?) {
        guard let pane, pane.window != nil, state.secondaryTabID == nil, state.activeSplitGroupID == nil,
            let tab = selectedTab, controllers[tab.id] is WebController
        else { return }
        pane.display(controller(tab))
    }

    func prepareSelectedPage() {
        guard engine is WebKitBrowserEngine, let tab = selectedTab, controllers[tab.id] == nil else { return }
        _ = controller(tab)
    }

    func focusSelectedPage(_ id: UUID) {
        DispatchQueue.main.async { [weak self] in self?.focusMountedPage(id) }
    }

    func focusMountedPage(_ id: UUID) {
        guard palette == nil, peek == nil, library == nil, selectedTab?.id == id,
            let controller = controllers[id]
        else { return }
        // A row rested on from the keyboard keeps the keys: opening it must not hand them to the page.
        guard sidebarFocus.row == nil else { return }
        let view = (controller as? WebController)?.web ?? controller.renderView
        guard let window = view.window, window.isKeyWindow, window.attachedSheet == nil,
            !view.isHiddenOrHasHiddenAncestor
        else { return }
        if (window.firstResponder as? NSView)?.isDescendant(of: view) != true {
            window.makeFirstResponder(view)
        }
        // A sidebar gesture can arm Type Travel before the layout pass ends.
        DispatchQueue.main.async { [weak self, weak window] in
            guard self?.selectedTab?.id == id, KeyboardFocus.pageOrField(window?.firstResponder) else {
                return
            }
            self?.releaseSidebarTyping()
        }
    }

    func openPlan(
        for url: URL, from space: UUID, route: Bool = true, external: Bool = false, reuse: Bool = true
    )
        -> BrowserState.OpenPlan
    {
        if reuse && urlIndex == nil { urlIndex = TabURLIndex(state.tabs) }
        return state.openPlan(
            for: url, from: space, route: route, external: external, reuse: reuse,
            index: urlIndex, spaceOnly: isolatesWebsite(
                url, profileID: readIndex.spaces[space]?.profileID ?? state.currentSpace.profileID))
    }

    @discardableResult func open(
        _ text: String, replace: Bool = false, route: Bool = true, profileID: UUID? = nil,
        external: Bool = false,
        websiteSpace: UUID? = nil
    ) -> UUID? {
        guard !isApplyingConfiguration, !isShuttingDown else { return nil }
        let profile = profileID ?? state.currentSpace.profileID
        guard let url = state.searchURL(text, profileID: profile),
            let defaultSpace = state.preferredSpaceID(for: profile)
        else {
            message = "请输入有效网址或搜索内容，并确认来源 Profile 仍然存在。"
            return nil
        }
        let space =
            if isolatesWebsite(url, profileID: profile), let websiteSpace,
                readIndex.spaces[websiteSpace]?.profileID == profile
            { websiteSpace } else { defaultSpace }
        if replace, let id = state.selectedTabs[space.uuidString] {
            let pane = mountedSinglePaneHost()
            guard
                change({ state in
                    if state.currentSpaceID != space { state.switchSpace(space) }
                    state.navigate(id, to: url.absoluteString, recordHistory: false)
                }), let tab = tab(id)
            else { return nil }
            CrashLog.noteOpen(url)
            // Mount before the new load. A request issued with no window is dropped.
            prepareSelectedPage()
            mountSelectedPage(in: pane)
            controller(tab).load(url.absoluteString)
            palette = nil
            return id
        }
        let plan = openPlan(for: url, from: space, route: route && !replace, external: external)
        return open(url, in: plan, profile: profile)
    }

    private func open(_ url: URL, in plan: BrowserState.OpenPlan, profile: UUID) -> UUID? {
        if plan.littleArc, let openInLittleArc {
            palette = nil
            openInLittleArc(URLRequest(url: url), profile, plan.spaceID)
            return nil
        }
        var opened: UUID?
        let pane = mountedSinglePaneHost()
        guard change({ opened = $0.open(url, in: plan) }) else { return nil }
        CrashLog.noteOpen(url)
        // 「在文件夹里新建标签页」files the new tab as a pinned tab. A tab that already existed is left alone.
        if let id = opened, plan.tabID == nil, let folderID = newTabFolderID,
            state.folders.contains(where: { $0.id == folderID && $0.spaceID == plan.spaceID })
        {
            newTabFolderID = nil
            change { state in
                state.move(id, to: plan.spaceID, folderID: folderID)
                state.setFolderCollapsed([folderID], false)
            }
            if state.selectedTab?.id == id { revealSearchSelection(id) }
        }
        palette = nil
        if !installingPopup {
            prepareSelectedPage()
            mountSelectedPage(in: pane)
            if let id = opened { focusSelectedPage(id) }
        }
        return opened
    }

    func openPopup(
        _ url: URL, from opener: WebController, configuration: WKWebViewConfiguration?, routeLink: Bool
    ) -> WebController? {
        guard !isApplyingConfiguration, !isShuttingDown, !isDisposed,
            let space = opener.websiteSpace, readIndex.spaces[space]?.profileID == opener.profileID,
            configuration == nil
                || configuration?.websiteDataStore === opener.web.configuration.websiteDataStore
        else { return nil }
        // Plain links may select an existing tab or follow a routing rule. A script or a form
        // needs its own window so WebKit can deliver the original navigation and window handle.
        let pane = mountedSinglePaneHost()
        let plan = openPlan(for: url, from: space, route: routeLink, reuse: routeLink)
        if plan.littleArc || plan.spaceID != space {
            // A routed link cannot take the opener's WebKit configuration across a storage boundary.
            _ = open(url, in: plan, profile: opener.profileID)
            return nil
        }
        if let existing = plan.tabID, controllers[existing] is WebController {
            // A new window for an address that is already open only selects that tab.
            // Returning nil tells WebKit not to create another view.
            _ = change { state in
                if state.currentSpaceID != plan.spaceID { state.switchSpace(plan.spaceID) }
                state.select(existing)
            }
            mountSelectedPage(in: pane)
            return nil
        }
        guard plan.tabID == nil else { return nil }
        installingPopup = true
        let id = open(url, in: plan, profile: opener.profileID)
        installingPopup = false
        guard let id, let tab = tab(id) else { return nil }
        // One view, created with WebKit's configuration when it supplied one. Mount it
        // before returning so `window.open` and the original request both have a window.
        // Do not build a second page and tear the first down inside `createWebViewWith`.
        let child = WebController(
            id: id, profileID: opener.profileID, store: self, dataStore: dataStore(opener.profileID),
            popup: configuration, isolatedSpace: configuration == nil ? nil : opener.isolatedSpace)
        register(child, for: tab)
        // Keep the opener on screen until the popup commits a real document. Removing it
        // inside `window.open` cancels the opener's `setTimeout` that navigates the child.
        // The child still has to be in the window, or WebKit drops that navigation.
        if let pane, child.renderView.superview !== pane {
            child.renderView.frame = pane.bounds
            child.renderView.autoresizingMask = [.width, .height]
            pane.addSubview(child.renderView, positioned: .below, relativeTo: nil)
        }
        return child
    }

    func revealPopup(_ controller: WebController) {
        guard !isDisposed, selectedTab?.id == controller.id, let pane = mountedSinglePaneHost() else {
            return
        }
        mountSelectedPage(in: pane)
    }

    @discardableResult func promoteTransient(_ controller: BrowserSession, to target: UUID? = nil) -> Bool {
        guard !controller.isDisposed, let url = controller.url,
            let space = target ?? (controller as? WebController)?.websiteSpace
                ?? state.preferredSpaceID(for: controller.profileID),
            let destination = readIndex.spaces[space]
        else { return false }
        // Only transfer the address. The destination owns its own Profile, cookies and extensions.
        let plan = state.openPlan(for: url, from: space, route: false, spaceOnly: true)
        guard open(url, in: plan, profile: destination.profileID) != nil else { return false }
        commandHost.revealMainWindow()
        return true
    }
    func close(_ id: UUID) {
        if change({ $0.close(id) }) { controllers.removeValue(forKey: id)?.dispose() }
    }
    func resetPinned(_ id: UUID) {
        change { $0.resetPinned(id) }
        if let tab = self.tab(id) { controller(tab).load(tab.url) }
    }
    func clearToday() {
        let ids = visibleTabs.filter { $0.location == .today }.map(\.id)
        guard !ids.isEmpty, !isApplyingConfiguration, !isShuttingDown else { return }
        change { $0.archiveTabs(Set(ids), automatic: false) }
    }
    func split() {
        if state.secondaryTabID != nil {
            change {
                $0.secondaryTabID = nil
                $0.activeSplitGroupID = nil
            }
            return
        }
        guard let selected = state.selectedTab else {
            palette = .newTab
            return
        }
        if let other = state.visibleTabs.first(where: { $0.id != selected.id && $0.location == .today }) {
            change { $0.split(with: other.id) }
        } else {
            change {
                let new = $0.open(URL(string: "https://example.com")!)
                $0.select(selected.id)
                $0.split(with: new)
            }
        }
    }
    func trimControllers() {
        guard !controllers.isEmpty else { return }
        let valid = controllers.compactMap { id, controller -> BrowserTab? in
            guard let tab = tab(id), tab.profileID == controller.profileID else { return nil }
            return tab
        }
        var keep = state.retainedTabIDs(
            from: valid, warmLimit: idleWarmLimit, strain: systemStrain, visits: pageVisits)
        for tab in valid {
            let starting = preloadTimeouts[tab.id] != nil && !tab.suspended && systemStrain == .calm
            if starting || controllers[tab.id]?.keepsRunningWhenIdle == true { keep.insert(tab.id) }
        }
        for id in Array(controllers.keys) where !keep.contains(id) {
            if let tab = tab(id), !tab.suspended, tab.profileID == controllers[id]?.profileID {
                evictedTabIDs.insert(id)
            }
            controllers.removeValue(forKey: id)?.dispose()
        }
    }

    func makeTransientController(
        id: UUID = UUID(), profileID: UUID, websiteSpace: UUID? = nil,
        popup: WKWebViewConfiguration? = nil, isolatedSpace: UUID? = nil
    ) -> BrowserSession {
        let controller: BrowserSession
        if let popup {
            // WebKit needs the supplied related-page configuration to preserve window.open and POSTs.
            controller = WebController(
                id: id, profileID: profileID, store: self, dataStore: dataStore(profileID),
                transient: true, popup: popup, isolatedSpace: isolatedSpace)
        } else {
            let profile = readIndex.profiles[profileID]!
            controller = engine.makeSession(id: id, profile: profile, store: self, transient: true)
        }
        (controller as? WebController)?.transientWebsiteSpace =
            websiteSpace ?? state.preferredSpaceID(for: profileID)
        trackTransient(controller)
        return controller
    }

    func makePrivateController(profileID: UUID, popup: WKWebViewConfiguration? = nil) -> WebController {
        let controller = WebController(
            profileID: profileID, store: self, dataStore: popup?.websiteDataStore ?? .nonPersistent(),
            transient: true, privateSession: true, popup: popup)
        trackTransient(controller)
        return controller
    }

    private func trackTransient(_ controller: BrowserSession) {
        transientControllers[controller.id] = WeakController(controller)
        controller.onDispose = { [weak self, id = controller.id] in
            self?.transientControllers.removeValue(forKey: id)
            self?.pendingCredentialSaves.removeValue(forKey: id)
        }
    }

    func dispose() {
        guard !isDisposed else { return }
        isDisposed = true
        cancelBackgroundLoads()
        for timeout in preloadTimeouts.values { timeout.cancel() }
        preloadTimeouts.removeAll()
        pageQR = nil
        tools = nil
        for lifetime in cookieLifetimes.values { lifetime.stop() }
        cookieLifetimes.removeAll()
        pendingCredentialSaves.removeAll()
        invalidateConfigurationWork()
        timer?.invalidate()
        timer = nil
        memoryPressure?.cancel()
        memoryPressure = nil
        inactiveTrimTask?.cancel()
        inactiveTrimTask = nil
        visitWakeup?.cancel()
        visitWakeup = nil
        for token in activityObservers { NotificationCenter.default.removeObserver(token) }
        activityObservers.removeAll()
        followTimer?.invalidate()
        followTimer = nil
        let all = Array(controllers.values) + transientControllers.values.compactMap(\.value)
        controllers.removeAll()
        evictedTabIDs.removeAll()
        transientControllers.removeAll()
        for controller in all { controller.dispose() }
        if #available(macOS 15.4, *) { (extensionHostStorage as? WebExtensionHost)?.dispose() }
        extensionHostStorage = nil
    }

    func owns(_ controller: BrowserSession) -> Bool {
        controllers[controller.id] === controller
            && tab(controller.id)?.profileID == controller.profileID
            && tab(controller.id)?.suspended == false
    }
    func update(_ controller: BrowserSession, finished: Bool, recovered: Bool = false) {
        guard owns(controller) else { return }
        let warming = finished && finishPreload(controller.id)
        if finished, !warming, !recovered, let url = controller.url {
            change {
                $0.navigate(
                    controller.id, to: url.absoluteString, title: controller.title, recordHistory: true)
            }
        }
        engineRevision &+= 1
    }

    /// Starts requested background pages after the main window has opened. A later request replaces an earlier wait.
    func scheduleBackgroundLoads() {
        cancelBackgroundLoads()
        guard !isShuttingDown, !isDisposed else { return }
        backgroundLoadTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled, let self else { return }
            self.preloadPages(self.state.pagesToPreload())
        }
    }

    func cancelBackgroundLoads() {
        backgroundLoadTask?.cancel()
        backgroundLoadTask = nil
        pendingPreloads.removeAll()
    }

    func preloadPages(_ pages: [BrowserTab]) {
        guard !isShuttingDown, !isDisposed else { return }
        let requested = Set(pages.map(\.id))
        pendingPreloads.removeAll { requested.contains($0) }
        pendingPreloads.append(contentsOf: pages.reversed().map(\.id))
        drainPreloads()
    }

    @discardableResult
    private func finishPreload(_ id: UUID) -> Bool {
        guard let timeout = preloadTimeouts.removeValue(forKey: id) else { return false }
        timeout.cancel()
        // A finish or disposal can be delivered inside a trim or navigation callback.
        Task { @MainActor [weak self] in
            guard let self, !self.isDisposed, !self.isShuttingDown else { return }
            self.trimControllers()
            self.drainPreloads()
        }
        return true
    }

    func preloadFailed(_ session: BrowserSession) {
        guard controllers[session.id] === session else { return }
        finishPreload(session.id)
    }

    private func drainPreloads() {
        guard !drainingPreloads, !isShuttingDown, !isDisposed, !isApplyingConfiguration else { return }
        drainingPreloads = true
        defer { drainingPreloads = false }
        while preloadTimeouts.count < Self.preloadLimit, let id = pendingPreloads.last {
            guard let tab = tab(id), tab.isKeptActive
                || (engine is WebKitBrowserEngine && state.taggedPagesLoadOnLaunch && tab.loadsWhenTagged)
            else {
                pendingPreloads.removeLast()
                continue
            }
            if systemStrain != .calm && !tab.isKeptActive { break }
            pendingPreloads.removeLast()
            if let existing = controllers[tab.id], existing.profileID == tab.profileID, !existing.isDisposed {
                continue
            }
            guard let profile = readIndex.profiles[tab.profileID] else { continue }
            // Enter a window before the request. A load started with no window is dropped.
            let session = engine.makeSession(id: tab.id, profile: profile, store: self, transient: false)
            // Selection can create the real session while this page is being built.
            if let existing = controllers[tab.id], existing.profileID == tab.profileID, !existing.isDisposed {
                session.dispose()
                continue
            }
            register(session, for: tab)
            // A rejected navigation or a missing delegate callback must not block the queue.
            preloadTimeouts[id] = Task { @MainActor [weak self, weak session] in
                try? await Task.sleep(for: .seconds(60))
                guard !Task.isCancelled, let self, let session, self.controllers[id] === session,
                    self.finishPreload(id), !self.contentAlreadyShows(id) else { return }
                session.stopLoading()
                session.failure = "后台载入超时，点击重新载入。"
            }
            mountPreload(session)
            session.load(tab.url)
            // Stay in the window so the request is not dropped, but stop painting over
            // the favorite cards. Sibling order alone leaves the page on top.
            // Never park a page the window is already showing.
            concealPreload(session)
        }
    }

    /// WebKit drops a load until the view is inside the on-screen window. Match the probe
    /// that adds the page to that window before `load`.
    private func mountPreload(_ session: BrowserSession) {
        let view = session.renderView
        guard view.window == nil else { return }
        guard let content = (workspaceWindow ?? NSApp.mainWindow ?? NSApp.keyWindow)?.contentView else { return }
        view.frame = NSRect(x: 0, y: 0, width: 320, height: 240)
        content.addSubview(view)
        view.layoutSubtreeIfNeeded()
    }

    /// Applies to every parked page, not only the one currently on top. Selecting the
    /// tab moves the view into the page host, which turns painting and hits back on.
    private func concealPreload(_ session: BrowserSession) {
        let view = session.renderView
        guard let content = view.superview, !pageIsHosted(view) else { return }
        (view as? PageSurfaceView)?.beginBackgroundLoad()
        content.addSubview(view, positioned: .below, relativeTo: nil)
    }

    private func pageIsHosted(_ view: NSView) -> Bool {
        var current: NSView? = view
        while let view = current {
            if view is WebPageHost { return true }
            current = view.superview
        }
        return false
    }
    func showPeek(_ navigation: URLRequest, profileID: UUID, websiteSpace: UUID? = nil) {
        peek = PeekRequest(navigation: navigation, profileID: profileID, websiteSpace: websiteSpace)
    }
    func promotePeek(url: URL? = nil) {
        guard let request = peek, let url = url ?? request.navigation.url else { return }
        if open(
            url.absoluteString, route: false, profileID: request.profileID,
            websiteSpace: request.websiteSpace) != nil
        {
            peek = nil
        }
    }
    func dismissCredentialPicker(_ request: CredentialPickerRequest) {
        guard credentialPicker?.id == request.id else { return }
        credentialPicker = nil
    }

    func fillCredential(_ credential: Credential, from request: CredentialPickerRequest) {
        guard credentialPicker?.id == request.id else { return }
        dismissCredentialPicker(request)
        fillCredential(credential, target: request.target)
    }

    private func fillCredential(_ credential: Credential, target: CredentialTarget) {
        guard let page = target.page else { return }
        Task {
            if await page.fillCredential(credential, target: target) {
                credentials.touch(credential.id)
            } else {
                message = "页面或表单已变化，请重新选择要填入的登录项。"
            }
        }
    }

    func suggestCredentialFill() {
        credentialPicker = nil
        guard let page = passwordController, let target = page.credentialTarget(manual: true) else { return }
        let matches = credentials.candidates(for: target.site, profileID: page.profileID, manual: true)
        if matches.count == 1, let only = matches.first, only.origin != nil {
            fillCredential(only, target: target)
        } else if matches.isEmpty {
            message = credentials.error ?? "当前站点和 Profile 没有可用的已保存登录项。"
        } else {
            credentialPicker = CredentialPickerRequest(
                target: target, host: target.site.origin, credentials: matches)
        }
    }

    func offerCredentialSave(_ login: CapturedLogin, from page: WebController) {
        guard page.store === self, page.credentialWindow != nil, login.site.allowsAutomaticLogin else {
            return
        }
        let matches = credentials.matchingAccounts(
            at: login.site, profileID: page.profileID, username: login.username)
        if credentials.error == nil
            && matches.contains(where: { $0.password.utf8.elementsEqual(login.password.utf8) })
        {
            pendingCredentialSaves.removeValue(forKey: page.id)
        } else {
            pendingCredentialSaves[page.id] = PendingCredentialSave(
                pageID: page.id, profileID: page.profileID,
                login: login, previous: matches.count == 1 ? matches.first : nil)
        }
    }

    func dismissCredentialSave(_ pending: PendingCredentialSave) {
        guard pendingCredentialSaves[pending.pageID]?.id == pending.id else { return }
        pendingCredentialSaves.removeValue(forKey: pending.pageID)
    }

    func acceptPendingCredentialSave(_ pending: PendingCredentialSave, from page: WebController) throws {
        guard pendingCredentialSaves[page.id]?.id == pending.id, page.profileID == pending.profileID,
            page.store === self, page.credentialWindow != nil
        else { return }
        if credentials.error != nil { credentials.reload() }
        let login = pending.login
        var entry =
            pending.previous
            ?? Credential(
                host: login.site.host, username: login.username,
                password: login.password, origin: login.site.origin, profileID: pending.profileID)
        entry.password = login.password
        try credentials.save(entry, replacing: pending.previous)
        dismissCredentialSave(pending)
    }

    func saveBoost(host: String, css: String, enabled: Bool, javascript: String = "") {
        change {
            $0.boosts.removeAll { $0.host == host.lowercased() }
            let script = javascript.trimmingCharacters(in: .whitespacesAndNewlines)
            if !css.isEmpty || !script.isEmpty {
                $0.boosts.append(
                    Boost(host: host, css: css, enabled: enabled, javascript: script.isEmpty ? nil : script))
            }
        }
        applyBoosts()
    }
    func applyBoosts() {
        for c in controllers.values { c.applyBoost() }
    }
    func addSpace() {
        if let name = prompt(title: "新建 Space", label: "Space 名称", initial: "新空间") {
            change {
                $0.addSpace(title: name, color: ["D8D1EF", "CADFD8", "F0D2C2", "CEDCEF"].randomElement()!)
            }
        }
    }
    func addFolder() {
        if let name = prompt(title: "新建文件夹", label: "文件夹名称", initial: "收藏") {
            // The same path as a sub-folder, so it takes the default icon and open state too.
            change { $0.addFolder(titled: name, parentID: nil) }
        }
    }
    func addSubfolder(in parentID: UUID) {
        if let name = prompt(title: "新建子文件夹", label: "文件夹名称", initial: "新建文件夹") {
            var created: UUID?
            change { created = $0.addFolder(titled: name, parentID: parentID) }
            if let created { revealFolder(created) }
        }
    }
    func renameFolder(_ id: UUID) {
        guard let folder = state.folders.first(where: { $0.id == id }) else { return }
        if let title = prompt(title: "重命名文件夹", label: "名称", initial: folder.title) {
            change { $0.renameFolder(id, title: title) }
        }
    }
    /// ⌥-click on a folder: its whole tree opens, or closes when every folder in it is open.
    func toggleFolderTree(_ id: UUID) { change { $0.toggleFolderTree(id) } }
    func setFolderTreeCollapsed(_ id: UUID, _ collapsed: Bool) {
        let tree = state.folderTree(id)
        guard !tree.isEmpty else { return }
        change { $0.setFolderCollapsed(tree, collapsed) }
    }
    func tabsInFolder(_ folderID: UUID) -> Int { state.tabs.filter { $0.folderID == folderID }.count }
    /// 「在分屏中打开全部标签页」
    func openFolderInSplit(_ folderID: UUID) {
        let ids = state.tabs.filter { $0.folderID == folderID }.map(\.id)
        change { $0.openSplit(ids) }
    }
    /// Opens the folders above `id` and scrolls the sidebar to that row.
    func revealFolder(_ id: UUID) {
        var ancestors: [UUID] = []
        var parent = state.folders.first { $0.id == id }?.parentID
        var seen = Set<UUID>()
        while let next = parent, seen.insert(next).inserted,
            let folder = state.folders.first(where: { $0.id == next })
        {
            ancestors.append(next)
            parent = folder.parentID
        }
        let closed = ancestors.filter { id in state.folders.first { $0.id == id }?.collapsed == true }
        if !closed.isEmpty { change { $0.setFolderCollapsed(closed, false) } }
        sidebarReveal = SidebarReveal(row: id)
    }
    /// Set by 「在文件夹里新建标签页」. The next new tab opened from the palette is filed there.
    private var newTabFolderID: UUID?
    func newTab(in folderID: UUID) {
        guard state.folders.contains(where: { $0.id == folderID }) else { return }
        newTabFolderID = folderID
        palette = .newTab
    }
    private func invalidateConfigurationWork() {
        configurationGeneration &+= 1
        followTask?.cancel()
        followTask = nil
        cancelBackgroundLoads()
        arcFollowCheckResult = nil
    }

    func setOfflineStage(_ stage: ArcOfflineImport.Stage?) {
        guard offlineImportStage != stage else { return }
        offlineImportStage = stage
    }

    /// Copies the support documents into the private archive, then imports history, logins,
    /// cookies, icon caches and extensions. Safe to re-run; each stage skips what it already has.
    @discardableResult
    func runOfflineImport(stages: Set<ArcOfflineImport.Stage> = Set(ArcOfflineImport.Stage.allCases))
        async -> ArcOfflineImport.Report
    {
        guard !isShuttingDown, !isDisposed else { return ArcOfflineImport.Report() }
        defer { setOfflineStage(nil) }
        var report = ArcOfflineImport.Report()
        if ArcSourceLocator.hasSidebar(ArcSourceLocator.liveDirectory) {
            setOfflineStage(.archive)
            do {
                _ = try await Task.detached(priority: .utility) {
                    try ArcOfflineBundle.archive()
                }.value
                // Refreshing the private Chromium copy is only possible while Arc is closed.
                do {
                    _ = try await Task.detached(priority: .utility) {
                        try ArcChromiumSnapshot.refresh()
                    }.value
                } catch let error as ArcChromiumSnapshot.SnapshotError {
                    // Same retry story as a refused archive copy: quitting Arc fixes it.
                    report.skipped.append(ArcOfflineGap.note(error.localizedDescription))
                } catch {
                    report.skipped.append(error.localizedDescription)
                }
                report.archived = true
                change { $0.arcImport?.offlineArchiveAt = Date() }
            } catch let error as ArcOfflineBundleError {
                // A refused copy is retryable: the usual cause is the live Arc rewriting its
                // documents, so the user is told what to do instead of only logging it.
                report.skipped.append(ArcOfflineGap.note(error.localizedDescription))
            } catch {
                report.skipped.append("离线归档失败：\(error.localizedDescription)")
            }
        } else if ArcSourceLocator.overrideDirectory() != nil {
            // An explicitly chosen source is archived wherever it lives, so a test copy works.
            setOfflineStage(.archive)
            do {
                _ = try await Task.detached(priority: .utility) {
                    try ArcOfflineBundle.archive(from: ArcConfigurationImporter.defaultDirectory)
                }.value
                report.archived = true
                change { $0.arcImport?.offlineArchiveAt = Date() }
            } catch let error as ArcOfflineBundleError {
                report.skipped.append(ArcOfflineGap.note(error.localizedDescription))
            } catch {
                report.skipped.append("离线归档失败：\(error.localizedDescription)")
            }
        }
        let imported = await ArcOfflineImport.run(store: self, scopes: stages)
        report.history += imported.history
        report.logins += imported.logins
        report.cookies += imported.cookies
        report.icons += imported.icons
        report.extensions += imported.extensions
        report.boosts += imported.boosts
        report.skipped.append(contentsOf: imported.skipped)
        let total =
            report.history + report.logins + report.cookies + report.icons + report.extensions + report.boosts
        // Keep the retry gaps on the session so the settings page can show them after the
        // transient message is gone. Only retryable notes are stored; the rest stay transient.
        change { state in
            state.arcImport?.offlineSkipped = report.skipped.filter { $0.hasPrefix(ArcOfflineGap.prefix) }
            state.arcImport?.offlineCopyPending =
                report.skipped.contains { $0.hasPrefix(ArcOfflineGap.prefix) }
            // A refused archive copy must not hide data that did come over: `hasOfflineData`
            // is about the takeover, not about the document copy alone.
            if total > 0, state.arcImport?.offlineArchiveAt == nil {
                state.arcImport?.offlineArchiveAt = Date()
            }
        }
        // The completion counts are visible in settings; no transient popup on success.
        if total > 0 {
            scheduleSave()
        } else if !report.skipped.isEmpty {
            message = report.skipped.joined(separator: "\n")
            if state.arcImport?.offlineCopyPending == true { scheduleSave() }
        }
        return report
    }

    func reimportArc(from directory: URL = ArcConfigurationImporter.defaultDirectory) async {
        guard !isApplyingConfiguration, !isShuttingDown, !isDisposed else { return }
        isApplyingConfiguration = true
        invalidateConfigurationWork()
        let generation = configurationGeneration
        defer { isApplyingConfiguration = false }
        do {
            let imported = try await configurationReader.readVerifiedState(from: directory)
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            _ = try await persistence.snapshot(state, reason: "before-arc-import")
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            let next = try ArcConfigurationPolicy.prepareImport(
                imported, mode: state.effectiveArcConfigurationMode, preserving: state)
            try next.validate()
            for controller in controllers.values { controller.dispose() }
            controllers.removeAll()
            evictedTabIDs.removeAll()
            state = next
            await saveNow()
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            onCommandsChanged?()
            startArcFollowTimer()
            if schedulesBackgroundLoads { scheduleBackgroundLoads() }
        } catch {
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            message = error.localizedDescription
        }
    }
    func pullArcConfiguration(force: Bool = false) {
        guard !isApplyingConfiguration, !isShuttingDown, !isDisposed, followTask == nil,
            state.isArcFollowEnabled, let source = state.arcImport
        else { return }
        let sourceDirectory = source.sourceDirectory
        let root = URL(fileURLWithPath: sourceDirectory)
        let pending = state.arcFollow?.pendingIncoming?["arcImport"]["fingerprints"].object
            .compactMapValues(\.string)
        let reference = (pending?.isEmpty == false ? pending : state.arcFollow?.sourceFingerprints) ?? [:]
        let generation = configurationGeneration
        let reader = configurationReader
        followTask = Task { [weak self] in
            let result: Result<ArcConfigurationReadResult, Error>
            do {
                result = .success(
                    try await reader.readUpdate(
                        from: root, referenceFingerprints: reference, force: force))
            } catch { result = .failure(error) }
            guard let self, generation == self.configurationGeneration else { return }
            defer { self.followTask = nil }
            guard !Task.isCancelled, !self.isDisposed, !self.isShuttingDown,
                !self.isApplyingConfiguration, self.state.isArcFollowEnabled,
                self.state.arcImport?.sourceDirectory == sourceDirectory
            else { return }
            self.applyArcUpdate(result, reference: reference)
        }
    }

    private func applyArcUpdate(
        _ result: Result<ArcConfigurationReadResult, Error>, reference: [String: String]
    ) {
        do {
            switch try result.get() {
            case .unchanged:
                arcFollowCheckResult = "本次检查没有新变化。"
            case .sourceChangedDuringRead:
                arcFollowCheckResult = "来源正在写入，可以稍后再检查。"
            case .updated(let incoming):
                let merged = try ArcConfigurationFollow.merge(local: state, incoming: incoming)
                if merged.changed {
                    applyFollowedWorkspace(merged.state)
                    scheduleSave()
                }
                arcFollowCheckResult = nil
                if merged.conflicts.isEmpty {
                    arcFollowCheckResult =
                        incoming.arcImport?.fingerprints == reference ? "本次检查没有新变化。" : "已更新。"
                }
            }
            arcFollowIssue = nil
        } catch { arcFollowIssue = "原 Arc 配置暂时无法合并，已保留当前会话。\(error.localizedDescription)" }
    }
    private func applyFollowedWorkspace(_ next: BrowserState) {
        let previous = state
        state = next
        // Discard retired tabs and mismatched Profiles before navigating any surviving page.
        trimControllers()
        for (id, controller) in controllers {
            guard let before = previous.tab(id), let after = tab(id) else { continue }
            if before.url != after.url {
                controller.load(after.url)
            } else {
                (controller as? WebController)?.synchronizeWebsiteSpace()
            }
            applyMuteState(controller, tab: after)
        }
        if previous.arcImport?.rawDocuments["StorableKeyBindings.json"]
            != state.arcImport?.rawDocuments["StorableKeyBindings.json"]
            || previous.spaces.map(\.title) != state.spaces.map(\.title)
        {
            onCommandsChanged?()
        }
    }
    func setArcFollow(_ enabled: Bool) {
        guard !isApplyingConfiguration, !isShuttingDown, !isDisposed else { return }
        do {
            state = try ArcConfigurationPolicy.select(enabled ? .followArc : .independent, in: state)
            invalidateConfigurationWork()
            if !enabled {
                followTimer?.invalidate()
                followTimer = nil
                arcFollowIssue = nil
            }
            scheduleSave()
            if enabled {
                startArcFollowTimer()
                pullArcConfiguration(force: true)
            }
            if schedulesBackgroundLoads { scheduleBackgroundLoads() }
        } catch { message = error.localizedDescription }
    }
    private func startArcFollowTimer() {
        guard state.isArcFollowEnabled, followTimer == nil, !isDisposed, !isShuttingDown else { return }
        let interval = TimeInterval(Self.arcFollowIntervalMinutes * 60)
        followTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.pullArcConfiguration() }
        }
    }
    func resolveArcFollow(_ resolution: ArcFollowResolution) async {
        guard state.arcFollow?.pendingIncoming != nil, !isApplyingConfiguration, !isShuttingDown, !isDisposed
        else { return }
        isApplyingConfiguration = true
        invalidateConfigurationWork()
        let generation = configurationGeneration
        defer { isApplyingConfiguration = false }
        do {
            _ = try await persistence.snapshot(state, reason: "before-arc-conflict")
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            let merged = try ArcConfigurationFollow.resolve(state, using: resolution)
            applyFollowedWorkspace(merged.state)
            await saveNow()
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            if schedulesBackgroundLoads { scheduleBackgroundLoads() }
        } catch {
            guard generation == configurationGeneration, !isShuttingDown, !isDisposed else { return }
            message = error.localizedDescription
        }
    }
    func showPreservedItem(_ item: ArcPreservedItem) {
        let alert = NSAlert()
        alert.messageText = item.title
        alert.informativeText =
            "这个原 Arc \(item.kind) 项目的 ID、层级、顺序和完整配置已保留。云端画布正文不在本机，这里只能另开一张本地画布，不会写入原文档。"
        alert.addButton(withTitle: "好")
        let drawing =
            item.kind.localizedCaseInsensitiveContains("easel")
            || item.kind.localizedCaseInsensitiveContains("note")
        if drawing { alert.addButton(withTitle: "用本地画布打开") }
        let response = alert.runModal()
        if drawing, response == .alertSecondButtonReturn {
            createCanvas(title: item.title)
        }
    }
    func rename(_ tab: BrowserTab) {
        if let name = prompt(title: "重命名标签", label: "标签名称", initial: tab.title) {
            change { $0.renameTab(tab.id, title: name) }
        }
    }
    func prompt(title: String, label: String, initial: String) -> String? {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = label
        alert.addButton(withTitle: "确定")
        alert.addButton(withTitle: "取消")
        let field = NSTextField(string: initial)
        field.frame = NSRect(x: 0, y: 0, width: 300, height: 25)
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let result = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? nil : result
    }

    var typeTravelMatches: [TypeTravelMatch] {
        guard !typeTravelQuery.isEmpty else { return [] }
        let locale = Locale.current
        if let cached = travelMatches, cached.query == typeTravelQuery, cached.locale == locale {
            return cached.matches
        }
        let matches = TypeTravel.matches(in: state, query: typeTravelQuery)
        travelMatches = (typeTravelQuery, locale, matches)
        return matches
    }
    var typeTravelMatch: TypeTravelMatch? {
        let matches = typeTravelMatches
        guard !matches.isEmpty else { return nil }
        return matches[min(max(typeTravelIndex, 0), matches.count - 1)]
    }

    /// Drops the sidebar keyboard target so a query that already started cannot keep swallowing keys.
    func releaseSidebarTyping() {
        if sidebarKeyboard { sidebarKeyboard = false }
        if !typeTravelQuery.isEmpty { clearTypeTravel() }
        if let old = sidebarFocus.row {
            scheduleSidebarPreview(old, hovering: false)
            sidebarFocus.row = nil
        }
    }

    /// Returns true when the sidebar, not the page, should take this key.
    /// Website fields are often `WKContentView`, whose name does not contain `WKWeb`.
    /// Those keys stay with the page, and the sidebar target is cancelled so one captured
    /// letter cannot reset the timeout and swallow the rest.
    func consumeTypeTravel(_ event: NSEvent) -> Bool {
        guard palette == nil, library == nil, iconPicker == nil, credentialPicker == nil, peek == nil,
            pageQR == nil, tools == nil, !showFind
        else { return false }
        let window = event.window ?? NSApp.keyWindow
        if window?.attachedSheet != nil || KeyboardFocus.pageOrField(window?.firstResponder) {
            releaseSidebarTyping()
            return false
        }
        guard sidebarKeyboard || !typeTravelQuery.isEmpty else { return false }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.contains(.command) || flags.contains(.option) || flags.contains(.control) { return false }
        // No query typed: the sidebar's own keys walk a focus ring along its rows.
        if typeTravelQuery.isEmpty, consumeSidebarRowKey(event) { return true }
        switch event.keyCode {
        case 53:
            guard !typeTravelQuery.isEmpty else { return false }
            clearTypeTravel()
            return true
        case 51, 117:
            guard !typeTravelQuery.isEmpty else { return false }
            typeTravelQuery.removeLast()
            typeTravelIndex = 0
            armTypeTravelTimer()
            return true
        case 36, 76:
            guard !typeTravelQuery.isEmpty else { return false }
            activateTypeTravel()
            return true
        case 125, 126:
            guard !typeTravelQuery.isEmpty else { return false }
            let count = max(typeTravelMatches.count, 1)
            typeTravelIndex = (typeTravelIndex + (event.keyCode == 125 ? 1 : count - 1)) % count
            armTypeTravelTimer()
            return true
        default:
            guard let text = event.charactersIgnoringModifiers, text.count == 1,
                let scalar = text.unicodeScalars.first,
                CharacterSet.alphanumerics.contains(scalar) || text == "-" || text == "."
            else { return false }
            // A query takes the highlight over from the focus ring.
            sidebarFocus.row = nil
            typeTravelQuery += text.lowercased()
            typeTravelIndex = 0
            armTypeTravelTimer()
            return true
        }
    }

    func activateTypeTravel() {
        guard let match = typeTravelMatch else {
            clearTypeTravel()
            return
        }
        switch match.kind {
        case .tab:
            select(match.id)
            revealSearchSelection(match.id)
        case .space: switchSpace(match.id)
        case .folder:
            change { state in
                if let index = state.folders.firstIndex(where: { $0.id == match.id }) {
                    state.folders[index].collapsed = false
                }
            }
        }
        clearTypeTravel()
    }

    func clearTypeTravel() {
        typeTravelTimer?.invalidate()
        typeTravelTimer = nil
        typeTravelQuery = ""
        typeTravelIndex = 0
    }

    private func armTypeTravelTimer() {
        typeTravelTimer?.invalidate()
        guard !typeTravelQuery.isEmpty else { return }
        typeTravelTimer = Timer.scheduledTimer(withTimeInterval: 1.4, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.clearTypeTravel() }
        }
    }

    private var cloudCursorFile: URL {
        repository.file.deletingLastPathComponent().appendingPathComponent("cloud-sync-cursor.json")
    }
    private var cloudDirectoryFile: URL {
        repository.file.deletingLastPathComponent().appendingPathComponent("cloud-directory.txt")
    }
    private var cloudBookmarkFile: URL {
        repository.file.deletingLastPathComponent().appendingPathComponent("cloud-folder.bookmark")
    }

    /// Real sessions only. Custom test files must not attach the user's iCloud folder.
    func resumeCloudSync() {
        if let url = resolveCloudDirectory() {
            cloudDirectory = url
            cloudStatus = state.cloudSync?.enabled == true ? "正在检查同步文件夹。" : "已记住同步文件夹，可在设置中开启。"
            if state.cloudSync?.enabled == true {
                startCloudTimer()
                refreshCloud()
            }
            return
        }
        cloudStatus = "未选择同步文件夹。ad-hoc 签名不能使用 iCloud 容器，请选择 iCloud 云盘中的文件夹。"
        Task.detached { [weak self] in
            let ubiquity = CloudSessionSync.ubiquityDirectory()
            await MainActor.run {
                guard let self, self.cloudDirectory == nil, let ubiquity else { return }
                self.cloudDirectory = ubiquity
                self.cloudStatus =
                    self.state.cloudSync?.enabled == true ? "正在使用 iCloud 容器。" : "已发现 iCloud 容器，可在设置中开启。"
                if self.state.cloudSync?.enabled == true {
                    self.startCloudTimer()
                    self.refreshCloud()
                }
            }
        }
    }

    func useCloudDirectory(_ url: URL) {
        _ = url.startAccessingSecurityScopedResource()
        if let data = try? url.bookmarkData(
            options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        {
            try? data.write(to: cloudBookmarkFile, options: .atomic)
        }
        try? url.path.write(to: cloudDirectoryFile, atomically: true, encoding: .utf8)
        cloudDirectory = url
        setCloudSync(enabled: true)
    }

    func setCloudSync(enabled: Bool) {
        if enabled, cloudDirectory == nil {
            message = "请先选择同步文件夹。iCloud 云盘中的文件夹即可，不需要开发者证书。"
            return
        }
        guard
            change({ state in
                var bookmark = state.cloudSync ?? CloudSyncBookmark(enabled: enabled)
                bookmark.enabled = enabled
                state.cloudSync = bookmark
            })
        else { return }
        if enabled {
            cloudStatus = "云同步已开启。"
            startCloudTimer()
            refreshCloud()
        } else {
            cloudTimer?.invalidate()
            cloudTimer = nil
            cloudConflict = nil
            cloudStatus = "云同步已关闭，正在通知其他设备。"
            pushCloudIfNeeded()
        }
    }

    func adoptCloudConflict() {
        guard let remote = cloudConflict, let device = state.cloudSync?.deviceID else { return }
        applyAdopted(remote, deviceID: device, enabled: state.cloudSync?.enabled ?? true)
    }

    func keepLocalCloudConflict() {
        guard let remote = cloudConflict else { return }
        var cursor = CloudSessionSync.loadCursor(from: cloudCursorFile)
        cursor.lastSeenRemoteRevision = remote.revision
        cursor.lastSeenRemoteDeviceID = remote.deviceID
        try? CloudSessionSync.saveCursor(cursor, to: cloudCursorFile)
        cloudConflict = nil
        cloudStatus = "已保留本机，正在覆盖同步文件夹。"
        pushCloudIfNeeded()
    }

    private func resolveCloudDirectory() -> URL? {
        if let data = try? Data(contentsOf: cloudBookmarkFile) {
            var stale = false
            if let url = try? URL(
                resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil,
                bookmarkDataIsStale: &stale)
            {
                _ = url.startAccessingSecurityScopedResource()
                if FileManager.default.fileExists(atPath: url.path) { return url }
            }
        }
        guard
            let path = try? String(contentsOf: cloudDirectoryFile, encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines), !path.isEmpty,
            FileManager.default.fileExists(atPath: path)
        else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private func startCloudTimer() {
        guard cloudTimer == nil, !isDisposed, !isShuttingDown else { return }
        cloudTimer = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshCloud() }
        }
    }

    private func pushCloudIfNeeded() { refreshCloud() }

    private func refreshCloud() {
        guard let directory = cloudDirectory, state.cloudSync != nil, !applyingCloud, !isShuttingDown,
            !isDisposed
        else { return }
        let cursorFile = cloudCursorFile
        Task.detached { [weak self] in
            let cursor = CloudSessionSync.loadCursor(from: cursorFile)
            do {
                let remote = try CloudSessionSync.pull(from: directory)
                await MainActor.run { self?.applyCloud(remote: remote, cursor: cursor, directory: directory) }
            } catch {
                await MainActor.run { self?.cloudStatus = error.localizedDescription }
            }
        }
    }

    private func applyCloud(remote: CloudSyncEnvelope?, cursor: CloudSyncCursor, directory: URL) {
        guard !isDisposed, !isShuttingDown, !applyingCloud else { return }
        switch CloudSessionSync.decide(local: state, remote: remote, cursor: cursor) {
        case .none:
            cloudStatus = "云同步已是最新。"
        case .push:
            let snapshot = state
            let revision = snapshot.cloudSync?.revision ?? cursor.lastPushedRevision
            let cursorFile = cloudCursorFile
            Task.detached { [weak self] in
                do {
                    try CloudSessionSync.push(snapshot, to: directory)
                    var next = cursor
                    next.lastPushedRevision = revision
                    try CloudSessionSync.saveCursor(next, to: cursorFile)
                    await MainActor.run {
                        self?.cloudConflict = nil
                        self?.cloudStatus = snapshot.cloudSync?.enabled == true ? "已推送到同步文件夹。" : "已同步关闭状态。"
                    }
                } catch {
                    await MainActor.run { self?.cloudStatus = "云同步推送失败：\(error.localizedDescription)" }
                }
            }
        case .adopt(let remote):
            guard let device = state.cloudSync?.deviceID else { return }
            applyAdopted(remote, deviceID: device, enabled: state.cloudSync?.enabled ?? true)
        case .conflict(let remote):
            cloudConflict = remote
            cloudStatus = "本机和云端都有新修改，已保留本机。可在设置里选择采用哪一边。"
        }
    }

    private func applyAdopted(_ remote: CloudSyncEnvelope, deviceID: UUID, enabled: Bool) {
        applyingCloud = true
        defer { applyingCloud = false }
        do {
            var snapshot = CloudSessionSync.adopt(
                remote, keeping: deviceID, enabled: enabled, localProfiles: readIndex.profiles)
            // A snapshot from before this list encodes nothing. Do not treat that as
            // "clear the addresses configured on this Mac". An explicit empty list still clears.
            for i in snapshot.profiles.indices where snapshot.profiles[i].spaceCookieSites == nil {
                snapshot.profiles[i].spaceCookieSites = readIndex.profiles[snapshot.profiles[i].id]?.spaceCookieSites
            }
            snapshot.websiteAutomationPaused = state.websiteAutomationPaused
            if snapshot.residentWebsites == nil { snapshot.residentWebsites = state.residentWebsites }
            // Same rule for the visit-clock override: an old snapshot that omits it
            // must not clear what this Mac configured.
            if snapshot.pageActivityTiming == nil { snapshot.pageActivityTiming = state.pageActivityTiming }
            // Reading the original Arc is a choice made on this Mac.
            let adopted = try ArcConfigurationPolicy.select(
                state.isArcFollowEnabled ? .followArc : .independent, in: snapshot)
            try adopted.validate()
            state = adopted
            trimControllers()
            reapplyPageActivity()
            if schedulesBackgroundLoads { scheduleBackgroundLoads() }
            var cursor = CloudSessionSync.loadCursor(from: cloudCursorFile)
            cursor.lastPushedRevision = remote.revision
            cursor.lastSeenRemoteRevision = remote.revision
            cursor.lastSeenRemoteDeviceID = remote.deviceID
            try CloudSessionSync.saveCursor(cursor, to: cloudCursorFile)
            cloudConflict = nil
            cloudStatus = "已采用云端会话。"
            scheduleSave()
        } catch {
            message = "云端会话未通过校验，已保留本机。\(error.localizedDescription)"
        }
    }
}

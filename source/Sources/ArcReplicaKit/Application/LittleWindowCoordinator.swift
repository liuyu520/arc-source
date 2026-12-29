import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI
import WebKit

/// Each tab keeps its original Profile, website storage and live navigation stack.
@MainActor final class LittleTab: Identifiable {
    let controller: BrowserSession
    let source: UUID
    let initialURL: URL?
    let id: UUID
    var lastActive = Date()
    var draft: String?

    init(controller: BrowserSession, source: UUID, initialURL: URL?) {
        id = controller.id
        self.controller = controller
        self.source = source
        self.initialURL = initialURL
    }

    func destination(in state: BrowserState) -> Space? {
        state.spaces.first { $0.id == source && $0.profileID == controller.profileID }
            ?? state.spaces.first { $0.profileID == controller.profileID }
    }

    var title: String {
        if let title = controller.title, !title.isEmpty { return title }
        guard let url = controller.url ?? initialURL, url.absoluteString != "about:blank" else { return "新标签页" }
        return url.displayHost ?? url.absoluteString
    }

    var archiveTab: BrowserTab? {
        guard let store = controller.store, let space = destination(in: store.state),
            let url = controller.url ?? initialURL,
            ["http", "https"].contains(url.scheme?.lowercased()), url.host != nil
        else { return nil }
        return BrowserTab(
            id: id, spaceID: space.id, profileID: controller.profileID, title: title, url: url.absoluteString,
            now: lastActive)
    }
}

@MainActor final class LittleWindowSession: ObservableObject {
    let window: NSWindow
    let isPrivate: Bool
    @Published private(set) var tabs: [LittleTab]
    @Published private(set) var selected: LittleTab
    @Published var focusRequest = 0
    var controller: BrowserSession { selected.controller }
    var newTab: () -> Void = {}

    init(window: NSWindow, tab: LittleTab, isPrivate: Bool) {
        self.window = window
        self.isPrivate = isPrivate
        tabs = [tab]
        selected = tab
    }

    func append(_ tab: LittleTab) {
        tabs.append(tab)
        select(tab)
    }

    func select(_ tab: LittleTab) {
        guard tab !== selected, tabs.contains(where: { $0 === tab }) else { return }
        let host = controller.renderView.superview as? WebPageHost
        window.makeFirstResponder(nil)
        selected.lastActive = Date()
        selected = tab
        tab.lastActive = Date()
        // As in the workspace, swap immediately: WebKit can drop a request before the next SwiftUI pass.
        if tab.controller is WebController { host?.display(tab.controller) }
    }

    func cycle(_ offset: Int) {
        guard tabs.count > 1, let i = tabs.firstIndex(where: { $0 === selected }) else { return }
        select(tabs[(i + offset + tabs.count) % tabs.count])
    }

    func selectNumber(_ number: Int) {
        let index = number == 9 ? tabs.count - 1 : number - 1
        if tabs.indices.contains(index) { select(tabs[index]) }
    }

    @discardableResult func performTabCommand(_ command: BrowserCommandID) -> Bool {
        guard !isPrivate else { return false }
        switch command {
        case .newTab: newTab()
        case .nextTab: cycle(1)
        case .closeTab: close(selected)
        default: return false
        }
        return true
    }

    @discardableResult func promote(to space: UUID) -> Bool {
        let tab = selected
        guard let store = controller.store, store.promoteTransient(controller, to: space) else { return false }
        close(tab, archive: false)
        return true
    }

    func close(_ tab: LittleTab, archive: Bool = true, automatic: Bool = false, now: Date = Date()) {
        guard let index = tabs.firstIndex(where: { $0 === tab }) else { return }
        if archive, !isPrivate, let store = tab.controller.store, let item = tab.archiveTab {
            guard store.change({ $0.archiveLittleArc(item, automatic: automatic, now: now) }) else { return }
        }
        if tab === selected, tabs.count > 1 {
            select(tabs[index + 1 < tabs.count ? index + 1 : index - 1])
        }
        tabs.remove(at: index)
        tab.controller.dispose()
        if tabs.isEmpty { window.close() }
    }

    var tabsForArchive: [BrowserTab] {
        guard !isPrivate else { return [] }
        return tabs.compactMap(\.archiveTab).sorted { $0.lastUsedAt < $1.lastUsedAt }
    }

    func finish() {
        let entries = tabsForArchive
        if !entries.isEmpty, let store = controller.store, !store.isShuttingDown {
            store.change { state in
                for tab in entries { state.archiveLittleArc(tab, automatic: false) }
            }
        }
        for tab in tabs { tab.controller.dispose() }
        tabs.removeAll()
        window.contentView = nil
        window.delegate = nil
    }
}

@MainActor final class LittleWindowCoordinator: NSObject, NSWindowDelegate {
    private var sessions: [ObjectIdentifier: LittleWindowSession] = [:]
    var windows: [NSWindow] { sessions.values.map(\.window) }
    var tabsForQuit: [BrowserTab] { sessions.values.flatMap(\.tabsForArchive) }

    @discardableResult func open(
        store: BrowserStore, url: URL? = nil, profileID: UUID? = nil, websiteSpace: UUID? = nil,
        privateSession: Bool = false, popup: WKWebViewConfiguration? = nil, request: URLRequest? = nil,
        isolatedSpace: UUID? = nil
    ) -> NSWindow {
        let profile = profileID ?? store.state.currentSpace.profileID
        let source = websiteSpace ?? store.state.preferredSpaceID(for: profile) ?? store.state.currentSpaceID
        let controller =
            privateSession
            ? store.makePrivateController(profileID: profile, popup: popup)
            : store.makeTransientController(
                profileID: profile, websiteSpace: source, popup: popup, isolatedSpace: isolatedSpace)
        let navigation = request ?? url.map { URLRequest(url: $0) }
        let tab = LittleTab(controller: controller, source: source, initialURL: navigation?.url)
        let session: LittleWindowSession
        if !privateSession, let existing = sessions.values.first(where: {
            !$0.isPrivate && $0.controller.store === store
        }) {
            session = existing
            existing.append(tab)
        } else {
            session = makeWindow(store: store, tab: tab, privateSession: privateSession)
        }
        if let page = controller as? WebController {
            page.openWindowChild = { [weak self, weak store, weak page] configuration in
                guard let self, let store, let page, !page.isDisposed,
                    !store.isApplyingConfiguration, !store.isShuttingDown,
                    store.readIndex.spaces[source]?.profileID == profile,
                    configuration.websiteDataStore === page.web.configuration.websiteDataStore
                else { return nil }
                let child = self.open(
                    store: store, profileID: profile, websiteSpace: source, privateSession: privateSession,
                    popup: configuration, isolatedSpace: page.isolatedSpace)
                return self.controller(for: child) as? WebController
            }
            if !privateSession, popup != nil {
                page.closeLittleChild = { [weak session, weak tab] discard in
                    guard let session, let tab else { return }
                    session.close(tab, archive: !discard)
                }
            }
        }
        let window = session.window
        if !ArcReplicaApplication.checkingHeadlessRuntime {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
        }
        window.contentView?.layoutSubtreeIfNeeded()
        if let navigation { controller.load(navigation) }
        return window
    }

    private func makeWindow(store: BrowserStore, tab: LittleTab, privateSession: Bool) -> LittleWindowSession {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 820, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.title = privateSession ? "私密 · \(AppIdentity.current.displayName)" : "Little Arc"
        window.tabbingMode = .disallowed
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 560, height: 340)
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.isReleasedWhenClosed = false
        window.delegate = self
        let session = LittleWindowSession(window: window, tab: tab, isPrivate: privateSession)
        if !privateSession {
            session.newTab = { [weak self, weak store, weak session] in
                guard let store, let session, let space = session.selected.destination(in: store.state) else { return }
                self?.open(store: store, profileID: space.profileID, websiteSpace: space.id)
            }
        }
        sessions[ObjectIdentifier(window)] = session
        let host = NSHostingView(rootView: LittleView(store: store, session: session))
        host.sizingOptions = []
        window.contentView = host
        window.center()
        return session
    }

    func session(for window: NSWindow?) -> LittleWindowSession? {
        window.flatMap { sessions[ObjectIdentifier($0)] }
    }

    func controller(for window: NSWindow) -> BrowserSession? { session(for: window)?.controller }

    func windowDidResignKey(_ notification: Notification) {
        session(for: notification.object as? NSWindow)?.selected.lastActive = Date()
    }

    func archiveIdle(now: Date) {
        for session in Array(sessions.values) {
            guard !session.isPrivate, session.window.attachedSheet == nil,
                let hours = session.controller.store?.state.littleArcInterval.hours, hours > 0
            else { continue }
            let due = session.tabs.filter { tab in
                !(tab === session.selected && session.window.isKeyWindow)
                    && !tab.controller.keepsRunningWhenIdle && !tab.controller.loading
                    && now.timeIntervalSince(tab.lastActive) >= hours * 3600 && tab.archiveTab != nil
            }
            for tab in due { session.close(tab, automatic: true, now: now) }
        }
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        sessions.removeValue(forKey: ObjectIdentifier(window))?.finish()
    }

    func closeAll() { for window in windows { window.close() } }
}

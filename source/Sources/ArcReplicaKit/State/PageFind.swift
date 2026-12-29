import AppKit
import ArcReplicaCore
import Combine

/// Only the bar observes keystrokes and matches. The tab remembers its query without persisting page text.
@MainActor final class PageFind: ObservableObject {
    struct Memory {
        var query = ""
        var index = 0
        var literal = false
        var fromSelection = false
    }

    struct TabHit: Identifiable {
        let id: UUID
        let title: String
        let count: Int
        let controller: ObjectIdentifier
        let generation: Int
    }

    private weak var store: BrowserStore?
    private weak var page: BrowserSession?
    private var search: Task<Void, Never>?
    private var scan: Task<Void, Never>?
    private var selection: Task<Void, Never>?
    private var hideHighlight: Task<Void, Never>?
    private var idleTimeout: Task<Void, Never>?
    private var activeRequest: UUID?
    private var usingNativeFind = false
    private var restoreOnClose = false
    private var requestedPosition: Int?
    private var fromSelection = false

    @Published private(set) var query = ""
    @Published private(set) var literal = false
    @Published private(set) var result = PageFindResult()
    @Published private(set) var message = ""
    @Published private(set) var acrossTabs = false
    @Published private(set) var tabHits: [TabHit] = []
    @Published private(set) var selectedHitID: UUID?
    @Published private(set) var scanning = false
    @Published private(set) var focusRequest = 0
    @Published private(set) var collapsed = false
    private(set) var lastActivity = ContinuousClock.now
    @Published var fieldFocused = false
    @Published var preview = false
    var index: Int { result.index }
    var total: Int { result.total }
    var isPresented: Bool { store?.showFind == true }

    init(store: BrowserStore) { self.store = store }

    func noteActivity() {
        lastActivity = .now
        idleTimeout?.cancel()
        guard isPresented else { return }
        // Only a deliberate Find interaction renews the deadline, even if the overlay is remounted.
        idleTimeout = Task { [weak self, lastActivity] in
            try? await Task.sleep(until: lastActivity + .seconds(180), clock: .continuous)
            guard !Task.isCancelled, self?.lastActivity == lastActivity else { return }
            self?.dismiss()
        }
    }

    func focus() {
        collapsed = false
        focusRequest &+= 1
        noteActivity()
    }

    func collapse() {
        guard !collapsed, !query.isEmpty, !acrossTabs, !preview,
            (store?.workspaceWindow?.firstResponder as? NSTextView)?.hasMarkedText() != true else { return }
        if fieldFocused, let web = (page as? WebController)?.web {
            web.window?.makeFirstResponder(web)
        }
        collapsed = true
    }

    private func attach(_ session: BrowserSession) {
        hideHighlight?.cancel()
        if session !== page {
            endSession()
            page = session
            query = session.findMemory.query
            literal = session.findMemory.literal
            fromSelection = session.findMemory.fromSelection
            requestedPosition = session.findMemory.index > 0 ? session.findMemory.index : nil
        }
    }

    func open(acrossTabs: Bool = false) {
        guard let store, let session = store.cachedActiveController, session.supportsFind else { return }
        let alreadyOpen = store.showFind && page === session
        let readSelection = !alreadyOpen || store.workspaceWindow.flatMap { WebController.focused(in: $0) } === session
        attach(session)
        let refresh = !alreadyOpen || self.acrossTabs || acrossTabs
        if self.acrossTabs != acrossTabs { changeScope() }
        preview = false
        store.showFind = true
        focus()
        guard refresh || readSelection else { return }
        selection?.cancel()
        guard readSelection, let web = session as? WebController else {
            if refresh { resumeQuery() }
            return
        }
        selection = Task { [weak self, weak web] in
            guard let web else { return }
            let text = await web.selectedFindText()
            guard !Task.isCancelled, let self, self.page === web else { return }
            if !text.isEmpty && text != self.query {
                self.setQuery(text, literal: true, delayed: false, fromSelection: true)
                self.focus()
            } else if refresh {
                self.resumeQuery()
            }
        }
    }

    func composing() {
        activeRequest = nil
        selection?.cancel()
        search?.cancel()
        scan?.cancel()
        noteActivity()
    }

    func edit(_ text: String) {
        noteActivity()
        setQuery(text, literal: literal && !fromSelection, delayed: true)
    }

    func toggleLiteral() {
        noteActivity()
        setQuery(query, literal: !literal, delayed: false)
    }

    private func setQuery(_ text: String, literal: Bool, delayed: Bool, fromSelection: Bool = false) {
        activeRequest = nil
        selection?.cancel()
        search?.cancel()
        scan?.cancel()
        query = text
        self.literal = literal
        self.fromSelection = fromSelection
        requestedPosition = nil
        result = PageFindResult()
        tabHits = []
        message = ""
        preview = false
        scanning = false
        resumeQuery(delayed: delayed)
    }

    private func resumeQuery(delayed: Bool = false) {
        if acrossTabs {
            scanTabs(delayed: delayed)
            return
        }
        page?.findMemory = Memory(
            query: query, index: requestedPosition ?? 0, literal: literal, fromSelection: fromSelection)
        if query.isEmpty {
            clearHighlights(clearOnly: true)
        } else {
            run(position: requestedPosition ?? 1, delayed: delayed)
        }
    }

    func move(backward: Bool) {
        if acrossTabs {
            guard !tabHits.isEmpty else { return }
            let current = tabHits.firstIndex { $0.id == selectedHitID } ?? 0
            let next = (current + (backward ? -1 : 1) + tabHits.count) % tabHits.count
            selectedHitID = tabHits[next].id
            noteActivity()
            return
        }
        guard let session = store?.cachedActiveController, !session.findMemory.query.isEmpty else { return }
        attach(session)
        selection?.cancel()
        noteActivity()
        // Return during the debounce submits the first match once. Repeated keys after submission
        // accumulate their destination even if WebKit hasn't returned the previous position yet.
        let position = requestedPosition.map { $0 + (backward ? -1 : 1) } ?? (backward ? 0 : 1)
        run(position: position, backward: backward)
    }

    func jump(to position: Int) {
        noteActivity()
        preview = false
        run(position: position)
    }

    func previews(startingAt offset: Int) {
        noteActivity()
        run(position: index, previewOffset: offset)
    }

    func contentsChanged(in web: WebController, requestID: String) {
        guard isPresented, page === web, !acrossTabs, !query.isEmpty,
            activeRequest?.uuidString == requestID, !usingNativeFind else { return }
        run(position: max(1, index), previewOffset: preview ? result.offset : nil, refresh: true)
    }

    private func run(
        position: Int, delayed: Bool = false, backward: Bool = false, previewOffset: Int? = nil, refresh: Bool = false
    ) {
        guard let page, !query.isEmpty else { return }
        search?.cancel()
        hideHighlight?.cancel()
        let requestID = UUID()
        activeRequest = requestID
        if !delayed { requestedPosition = position }
        search = Task { [weak self, weak page] in
            if delayed { try? await Task.sleep(for: .milliseconds(150)) }
            guard !Task.isCancelled, let self, let page, page === self.page, !page.isDisposed else { return }
            let matches = await (page as? WebController)?.findMatches(
                self.query, literal: self.literal, position: position, previewOffset: previewOffset,
                requestID: requestID, refresh: refresh)
            guard !Task.isCancelled, self.page === page, !page.isDisposed else { return }
            if let matches {
                self.result = matches
                self.requestedPosition = matches.index > 0 ? matches.index : nil
                page.findMemory.index = matches.index
                self.message = matches.error ?? (matches.total == 0 ? "无结果" : "")
            } else {
                // PDF and older WebKit keep the system find implementation and its Boolean feedback.
                self.usingNativeFind = true
                let found = await withCheckedContinuation { continuation in
                    page.find(self.query, backward: backward) { continuation.resume(returning: $0) }
                }
                guard !Task.isCancelled, self.page === page else { return }
                self.message = found ? "" : "无结果"
            }
            if self.store?.showFind == false {
                self.hideHighlight = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(3))
                    guard !Task.isCancelled else { return }
                    self?.endSession()
                }
            }
        }
    }

    func toggleScope() {
        selection?.cancel()
        changeScope()
        focus()
        resumeQuery()
    }

    private func changeScope() {
        activeRequest = nil
        search?.cancel()
        scan?.cancel()
        acrossTabs.toggle()
        scanning = false
        preview = false
        tabHits = []
        result = PageFindResult()
        message = ""
        if acrossTabs { clearHighlights(clearOnly: true) }
    }

    private func scanTabs(delayed: Bool = false) {
        scan?.cancel()
        tabHits = []
        selectedHitID = nil
        scanning = acrossTabs && !query.isEmpty
        guard scanning, let store, let page else { return }
        let space = store.state.currentSpaceID
        let tabs = store.visibleTabs.filter { $0.profileID == page.profileID && !$0.suspended }
        scan = Task { [weak self, weak store] in
            if delayed { try? await Task.sleep(for: .milliseconds(150)) }
            guard !Task.isCancelled, let self, let store else { return }
            for tab in tabs {
                guard !Task.isCancelled, store.state.currentSpaceID == space else { return }
                guard let candidate = store.controllers[tab.id] as? WebController,
                    candidate.profileID == tab.profileID, candidate.canCountPageMatches else { continue }
                let generation = candidate.navigationGeneration
                guard let match = await candidate.findMatches(self.query, literal: self.literal, position: 1, countOnly: true),
                    !Task.isCancelled, candidate.navigationGeneration == generation,
                    store.controllers[tab.id] === candidate, candidate.canCountPageMatches,
                    store.tab(tab.id)?.spaceID == tab.spaceID else { continue }
                if let error = match.error {
                    self.message = error
                    if error == "正则无效" { break }
                }
                guard match.total > 0 else { continue }
                self.tabHits.append(TabHit(
                    id: tab.id, title: tab.customTitle ?? tab.title, count: match.total,
                    controller: ObjectIdentifier(candidate), generation: generation))
                if self.selectedHitID == nil { self.selectedHitID = tab.id }
            }
            if !Task.isCancelled { self.scanning = false }
        }
    }

    func selectCurrentTabHit() {
        if let hit = tabHits.first(where: { $0.id == selectedHitID }) { select(hit) }
    }

    private func removeHit(_ id: UUID) {
        tabHits.removeAll { $0.id == id }
        if selectedHitID == id { selectedHitID = tabHits.first?.id }
    }

    func select(_ hit: TabHit) {
        guard let store, let target = store.controllers[hit.id] as? WebController,
            ObjectIdentifier(target) == hit.controller, target.navigationGeneration == hit.generation,
            target.canCountPageMatches, target.profileID == page?.profileID,
            store.visibleTabs.contains(where: { $0.id == hit.id && !$0.suspended && $0.profileID == target.profileID })
        else {
            removeHit(hit.id)
            return
        }
        let text = query, exact = literal, seeded = fromSelection
        if target !== page { store.select(hit.id) }
        guard store.cachedActiveController === target else { return }
        attach(target)
        acrossTabs = false
        store.showFind = true
        setQuery(text, literal: exact, delayed: false, fromSelection: seeded)
        focus()
    }

    func dismiss(restore: Bool = false) {
        restoreOnClose = restore
        if store?.showFind == true { store?.showFind = false } else { endSession() }
    }

    func leavePage() {
        if page != nil { dismiss() }
    }

    func documentChanged(_ session: BrowserSession) {
        if page === session { dismiss() }
        session.findMemory.index = 0
        if acrossTabs { removeHit(session.id) }
    }

    private func clearHighlights(clearOnly: Bool = false) {
        (page as? WebController)?.endFind(restore: restoreOnClose, clearOnly: clearOnly)
        if usingNativeFind {
            page?.find("", backward: false) { _ in }
            usingNativeFind = false
        }
    }

    func endSession() {
        idleTimeout?.cancel()
        activeRequest = nil
        selection?.cancel()
        search?.cancel()
        scan?.cancel()
        hideHighlight?.cancel()
        clearHighlights()
        restoreOnClose = false
        page = nil
        result = PageFindResult()
        message = ""
        query = ""
        requestedPosition = nil
        acrossTabs = false
        tabHits = []
        scanning = false
        preview = false
        fieldFocused = false
    }
}

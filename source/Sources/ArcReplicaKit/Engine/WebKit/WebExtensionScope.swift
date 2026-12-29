import AppKit
import ArcReplicaCore
import WebKit

/// One controller per website data store. In particular, `cookies.get()` with no
/// storeId must never resolve to a different Profile or to the shared jar of a Space.
struct WebExtensionActionChrome {
    var label = ""
    var enabled = true
    var badge = ""
    var hasOptions = false
}

@available(macOS 15.4, *)
@MainActor
final class WebExtensionScope: NSObject, WKWebExtensionControllerDelegate, WKWebExtensionWindow,
    NSPopoverDelegate
{
    let key: WebExtensionHost.ScopeKey
    let controller: WKWebExtensionController
    private weak var host: WebExtensionHost?
    private var store: BrowserStore? { host?.store }
    private(set) var contexts: [UUID: WKWebExtensionContext] = [:]
    var pending: [UUID: Task<Void, Never>] = [:]
    private var tabsByID: [UUID: WebExtensionBrowserTab] = [:]
    private var orderedTabs: [WebExtensionBrowserTab] = []
    private weak var activeTab: WebExtensionBrowserTab?
    private weak var popupAnchor: NSView?
    private var optionsPopover: NSPopover?
    private var needsRefresh = false

    init(host: WebExtensionHost, key: WebExtensionHost.ScopeKey, dataStore: WKWebsiteDataStore) {
        self.host = host
        self.key = key
        let config = WKWebExtensionController.Configuration(identifier: dataStore.identifier ?? key.profile)
        config.defaultWebsiteDataStore = dataStore
        config.webViewConfiguration = WebKitBrowserEngine.configuration(dataStore: dataStore)
        controller = WKWebExtensionController(configuration: config)
        super.init()
        controller.delegate = self
    }

    func load(_ package: WKWebExtension, id: UUID) throws {
        let context = WKWebExtensionContext(for: package)
        let identifier = id.uuidString.lowercased()
        context.uniqueIdentifier = identifier
        context.baseURL = URL(string: "webkit-extension://\(identifier)/")!
        // Only required permissions shown at install time are granted. Optional
        // permissions and hosts not requested by the manifest are not auto-approved.
        for permission in package.requestedPermissions {
            context.setPermissionStatus(.grantedExplicitly, for: permission)
        }
        for pattern in package.allRequestedMatchPatterns {
            context.setPermissionStatus(.grantedExplicitly, for: pattern)
        }
        try controller.load(context)
        contexts[id] = context
        refreshTabs()
        host?.invalidateAppearance()
    }

    func unload(_ id: UUID) throws {
        pending.removeValue(forKey: id)?.cancel()
        guard let context = contexts[id] else { return }
        for tab in orderedTabs { context.action(for: tab)?.closePopup() }
        context.action(for: nil)?.closePopup()
        try controller.unload(context)
        contexts[id] = nil
        if contexts.isEmpty {
            orderedTabs.removeAll()
            tabsByID.removeAll()
            activeTab = nil
        }
        host?.invalidateAppearance()
    }

    func contains(_ model: BrowserTab) -> Bool {
        guard model.profileID == key.profile, !model.suspended, let store else { return false }
        if let page = store.extensionPage(for: model.id) {
            return page.web.configuration.webExtensionController === controller
        }
        let space = URL(string: model.url).flatMap {
            store.isolatesWebsite($0, profileID: model.profileID) ? store.websiteSpace(for: model) : nil
        }
        return space == key.space
    }

    fileprivate func page(for id: UUID, restore: Bool = false) -> WebController? {
        if !restore {
            // WebKit asks for the views of background tabs during extension IPC. An unopened
            // tab has no view. For a live one, model(_:) verifies its current controller and scope.
            guard let live = store?.extensionPage(for: id), model(id) != nil else { return nil }
            return live
        }
        guard let tab = model(id), let page = store?.controller(tab) as? WebController,
            page.web.configuration.webExtensionController === controller else { return nil }
        return page
    }

    func scheduleTabRefresh() {
        guard !needsRefresh else { return }
        needsRefresh = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            needsRefresh = false
            refreshTabs()
        }
    }

    private func refreshTabs() {
        guard !contexts.isEmpty, let store else { return }
        let selected = store.selectedTab?.id
        let models = store.state.tabs.filter(contains)
        let previousTabs = tabsByID
        let previousActive = activeTab
        orderedTabs = models.map { model in
            previousTabs[model.id] ?? WebExtensionBrowserTab(id: model.id, scope: self)
        }
        tabsByID = Dictionary(uniqueKeysWithValues: orderedTabs.map { ($0.id, $0) })
        activeTab = selected.flatMap { tabsByID[$0] }
        for (id, tab) in previousTabs where tabsByID[id] == nil {
            controller.didCloseTab(tab, windowIsClosing: false)
        }
        for tab in orderedTabs where previousTabs[tab.id] == nil { controller.didOpenTab(tab) }
        if let activeTab, activeTab !== previousActive {
            controller.didActivateTab(activeTab, previousActiveTab: previousActive)
        }
    }

    func icon(for id: UUID, size: NSSize) -> NSImage? {
        guard let context = contexts[id] else { return nil }
        return context.action(for: activeTab)?.icon(for: size)
            ?? context.webExtension.icon(for: size)
    }

    func actionChrome(for id: UUID) -> WebExtensionActionChrome {
        guard let context = contexts[id] else { return WebExtensionActionChrome() }
        let action = context.action(for: activeTab)
        let badge = action?.badgeText.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return WebExtensionActionChrome(
            label: action?.label ?? "",
            enabled: action?.isEnabled ?? true,
            badge: String(badge.prefix(4)),
            hasOptions: context.optionsPageURL != nil)
    }

    func performShortcut(_ event: NSEvent) -> Bool {
        let ids = host?.items(in: key.profile).map(\.id) ?? []
        for id in ids {
            if let context = contexts[id], context.performCommand(for: event) { return true }
        }
        return false
    }

    func menuContributions(for id: UUID) -> (action: [NSMenuItem], commands: [NSMenuItem]) {
        guard let context = contexts[id] else { return ([], []) }
        let action = (context.action(for: activeTab)?.menuItems ?? []).compactMap(adoptMenuItem)
        let commands = context.commands.compactMap { command -> NSMenuItem? in
            let item = command.menuItem
            guard !item.title.isEmpty, let adopted = adoptMenuItem(item) else { return nil }
            return adopted
        }
        return (action, commands)
    }

    /// The shortcut shown beside the extension name. Prefers the toolbar-action command.
    func shortcutLabel(for id: UUID) -> String {
        guard let context = contexts[id] else { return "" }
        let commands = context.commands
        let actionIDs: Set<String> = ["_execute_action", "_execute_browser_action", "_execute_page_action"]
        if let command = commands.first(where: { actionIDs.contains($0.id) }),
            let label = formattedShortcut(command)
        {
            return label
        }
        return commands.compactMap { formattedShortcut($0) }.first ?? ""
    }

    private func formattedShortcut(_ command: WKWebExtension.Command) -> String? {
        if let key = command.activationKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty {
            return WebExtensionShortcutFormat.label(key: key, flags: command.modifierFlags)
        }
        let item = command.menuItem
        guard !item.keyEquivalent.isEmpty else { return nil }
        return WebExtensionShortcutFormat.label(
            key: item.keyEquivalent, flags: item.keyEquivalentModifierMask)
    }

    func presentOptionsPage(_ id: UUID, anchoredTo anchor: NSView) {
        optionsPopover?.performClose(nil)
        guard anchor.window != nil, let context = contexts[id], let url = context.optionsPageURL,
            let configuration = context.webViewConfiguration
        else { return }
        if let activeTab { context.userGesturePerformed(in: activeTab) }
        let web = PageWebView(
            frame: NSRect(x: 0, y: 0, width: 380, height: 460), configuration: configuration)
        let controller = NSViewController()
        controller.view = web
        let popover = NSPopover()
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = controller
        popover.contentSize = web.frame.size
        optionsPopover = popover
        web.load(URLRequest(url: url))
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
    }

    func popoverDidClose(_ notification: Notification) {
        guard let popover = notification.object as? NSPopover, popover === optionsPopover else { return }
        optionsPopover = nil
    }

    private func adoptMenuItem(_ item: NSMenuItem) -> NSMenuItem? {
        if item.menu == nil { return item }
        return item.copy() as? NSMenuItem
    }

    func webExtensionController(
        _ controller: WKWebExtensionController, didUpdate action: WKWebExtension.Action,
        forExtensionContext context: WKWebExtensionContext
    ) {
        host?.invalidateAppearance()
    }

    func performAction(_ id: UUID, anchoredTo anchor: NSView) {
        refreshTabs()
        guard let context = contexts[id], let action = context.action(for: activeTab), action.isEnabled else {
            return
        }
        popupAnchor = anchor
        context.performAction(for: activeTab)
    }

    func webExtensionController(
        _ controller: WKWebExtensionController, openWindowsFor context: WKWebExtensionContext
    )
        -> [any WKWebExtensionWindow]
    { [self] }

    func webExtensionController(
        _ controller: WKWebExtensionController, focusedWindowFor context: WKWebExtensionContext
    )
        -> (any WKWebExtensionWindow)?
    { self }

    func webExtensionController(
        _ controller: WKWebExtensionController, presentActionPopup action: WKWebExtension.Action,
        for context: WKWebExtensionContext, completionHandler: @escaping (Error?) -> Void
    ) {
        guard let anchor = popupAnchor, anchor.window != nil,
            let store, store.state.currentSpace.profileID == key.profile,
            store.extensionPage(for: store.selectedTab?.id)?.web.configuration.webExtensionController
                === controller,
            let popover = action.popupPopover
        else {
            completionHandler(WebExtensionHost.Failure.message("请从扩展菜单或地址栏上的扩展按钮，在当前网页打开弹窗。"))
            return
        }
        popover.behavior = .transient
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
        completionHandler(nil)
    }

    func tabs(for context: WKWebExtensionContext) -> [any WKWebExtensionTab] { orderedTabs }
    func activeTab(for context: WKWebExtensionContext) -> (any WKWebExtensionTab)? { activeTab }
    func windowType(for context: WKWebExtensionContext) -> WKWebExtension.WindowType { .normal }
    func isPrivate(for context: WKWebExtensionContext) -> Bool { false }

    fileprivate func model(_ id: UUID) -> BrowserTab? {
        guard let model = store?.tab(id), contains(model) else { return nil }
        return model
    }

    fileprivate func isActive(_ id: UUID) -> Bool { store?.selectedTab?.id == id }

    fileprivate func select(_ model: BrowserTab) { store?.select(model.id) }
    fileprivate func close(_ model: BrowserTab) { store?.close(model.id) }
}

@available(macOS 15.4, *)
@MainActor private final class WebExtensionBrowserTab: NSObject, WKWebExtensionTab {
    let id: UUID
    private weak var scope: WebExtensionScope?
    private var model: BrowserTab? { scope?.model(id) }
    private var page: WebController? { scope?.page(for: id) }

    init(id: UUID, scope: WebExtensionScope) {
        self.id = id
        self.scope = scope
    }

    func window(for context: WKWebExtensionContext) -> (any WKWebExtensionWindow)? { scope }
    func webView(for context: WKWebExtensionContext) -> WKWebView? { page?.web }
    func title(for context: WKWebExtensionContext) -> String? { page?.title ?? model?.title }
    func url(for context: WKWebExtensionContext) -> URL? {
        page?.url ?? model.flatMap { URL(string: $0.url) }
    }
    func isLoadingComplete(for context: WKWebExtensionContext) -> Bool { page?.web.isLoading != true }
    func isPinned(for context: WKWebExtensionContext) -> Bool { model.map { $0.location != .today } ?? false }
    func isSelected(for context: WKWebExtensionContext) -> Bool { scope?.isActive(id) == true }

    func loadURL(
        _ url: URL, for context: WKWebExtensionContext, completionHandler: @escaping (Error?) -> Void
    ) {
        let scheme = url.scheme?.lowercased()
        guard scheme == "https" || scheme == "http" || url.absoluteString == "about:blank" else {
            completionHandler(WebExtensionHost.Failure.message("扩展不能导航到这个网址。"))
            return
        }
        withPage(completionHandler) { $0.load(url.absoluteString) }
    }

    func reload(
        fromOrigin: Bool, for context: WKWebExtensionContext, completionHandler: @escaping (Error?) -> Void
    ) {
        withPage(completionHandler) { $0.reload(fromOrigin: fromOrigin) }
    }

    func activate(for context: WKWebExtensionContext, completionHandler: @escaping (Error?) -> Void) {
        guard let model else {
            completionHandler(unavailable)
            return
        }
        scope?.select(model)
        completionHandler(nil)
    }

    func close(for context: WKWebExtensionContext, completionHandler: @escaping (Error?) -> Void) {
        guard let model else {
            completionHandler(unavailable)
            return
        }
        scope?.close(model)
        completionHandler(nil)
    }

    private var unavailable: Error { WebExtensionHost.Failure.message("此标签页不在扩展当前的网站存储中。") }

    private func withPage(_ completion: (Error?) -> Void, _ operation: (WebController) -> Void) {
        guard let page = scope?.page(for: id, restore: true) else {
            completion(unavailable)
            return
        }
        operation(page)
        completion(nil)
    }
}

enum WebExtensionShortcutFormat {
    static func label(key: String, flags: NSEvent.ModifierFlags) -> String {
        let cleaned = flags.intersection(.deviceIndependentFlagsMask)
        var text = ""
        if cleaned.contains(.control) { text.append("⌃") }
        if cleaned.contains(.option) { text.append("⌥") }
        if cleaned.contains(.shift) { text.append("⇧") }
        if cleaned.contains(.command) { text.append("⌘") }
        text.append(displayKey(key))
        return text
    }

    private static func displayKey(_ key: String) -> String {
        switch key.lowercased() {
        case " ", "space": return "空格"
        case "\t", "tab": return "⇥"
        case "\u{7f}", "delete", "backspace": return "⌫"
        case "escape", "esc": return "⎋"
        case "up": return "↑"
        case "down": return "↓"
        case "left": return "←"
        case "right": return "→"
        default: return key.count == 1 ? key.uppercased() : key
        }
    }
}

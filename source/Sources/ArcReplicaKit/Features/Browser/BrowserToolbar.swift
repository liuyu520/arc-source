import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

@MainActor private func toolbarButton(
    _ id: BrowserCommandID, in store: BrowserStore, title: String? = nil, action: (() -> Void)? = nil
) -> some View {
    let command = BrowserCommands.definition(id)
    return Button(action: action ?? { store.perform(id) }) {
        if let title {
            Text(title).fixedSize().padding(.vertical, 4).padding(.horizontal, 4).contentShape(Rectangle())
        } else {
            Image(symbol: command.icon)
        }
    }.disabled(!store.canPerform(id)).help(store.commandHelp(id)).accessibilityLabel(command.title)
        .accessibilityIdentifier(InterfaceID.command(id))
}

struct BrowserToolbar: View {
    @ObservedObject var store: BrowserStore
    @State private var measure = ToolbarMeasure()
    var body: some View {
        let address = store.selectedTab?.displayHost ?? "搜索或输入网址"
        HStack(spacing: 12) {
            HStack(spacing: 12) {
                toolbarButton(.toggleSidebar, in: store)
                if let session = store.cachedActiveController {
                    BrowserNavigationControls(store: store, session: session).id(session.id)
                } else {
                    HStack(spacing: 12) {
                        Image(symbol: .back)
                        Image(symbol: .forward)
                        Image(symbol: .reload)
                    }.foregroundStyle(.tertiary)
                }
            }.reportToolbarWidth($measure.leading)
            Spacer(minLength: 2)
            HStack(spacing: 4) {
                Button {
                    store.perform(.address)
                } label: {
                    HStack(spacing: 7) {
                        Image(symbol: store.selectedTab?.url.hasPrefix("https:") == true ? .secure : .search)
                            .font(.system(size: 10))
                        Text(address).font(.system(size: TypeScale.body, weight: .medium))
                            .lineLimit(1).truncationMode(.middle)
                        Image(symbol: .down).font(.system(size: 8))
                    }.foregroundStyle(Ink.secondary).padding(.vertical, 4).padding(.horizontal, 14)
                        .background(Surface.field, in: RoundedRectangle(cornerRadius: Radius.sm))
                }.help(store.commandHelp(.address)).accessibilityLabel(
                    BrowserCommands.definition(.address).title
                ).accessibilityValue(address).accessibilityIdentifier(InterfaceID.command(.address))
                toolbarButton(.copyLink, in: store, title: "复制")
                toolbarButton(.editAddress, in: store, title: "编辑")
            }
            Spacer(minLength: 2)
            if #available(macOS 15.4, *), store.engine is WebKitBrowserEngine {
                // Rebuilding this AppKit button while a sidebar `.task` starts aborts launch.
                // Skip that update unless the pin layout or the extension catalog changed.
                WebExtensionsButton(
                    store: store, host: store.webExtensions, profile: store.state.currentSpace.profileID,
                    revision: store.webExtensions.appearanceRevision, measure: measure
                ).equatable()
            }
            HStack(spacing: 12) {
                toolbarButton(.split, in: store, action: confirmSplit)
                PageMenuControl(store: store).frame(width: 24, height: 24)
            }.reportToolbarWidth($measure.trailing)
        }.buttonStyle(.plain).foregroundStyle(Ink.secondary).font(
            .system(size: TypeScale.callout, weight: .medium)
        )
        .reportToolbarWidth($measure.total)
        .padding(.horizontal, 16)
    }

    private func confirmSplit() {
        let closing = store.state.secondaryTabID != nil
        let alert = NSAlert()
        alert.messageText = closing ? "关闭分屏？" : "开启分屏？"
        alert.informativeText =
            closing
            ? "将退出当前分屏组，仅保留主标签页。"
            : "当前标签页将与 Today 中的标签组成分屏。"
        alert.addButton(withTitle: closing ? "关闭" : "开启")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn { store.perform(.split) }
    }
}

struct ToolbarMeasure: Equatable {
    var total: CGFloat = 0
    var leading: CGFloat = 0
    var trailing: CGFloat = 0
}

extension View {
    fileprivate func reportToolbarWidth(_ width: Binding<CGFloat>) -> some View {
        onGeometryChange(for: CGFloat.self) {
            $0.size.width.rounded()
        } action: { value in
            // Sidebar tasks may be mounting in this layout pass.
            DispatchQueue.main.async {
                if width.wrappedValue != value { width.wrappedValue = value }
            }
        }
    }
}

private struct PageMenuControl: NSViewRepresentable {
    let store: BrowserStore

    func makeNSView(context: Context) -> PageMenuButton {
        let button = PageMenuButton()
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        button.image = NSImage(
            systemSymbolName: BrowserSymbol.more.rawValue, accessibilityDescription: nil
        )?.withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 13, weight: .medium))
        button.contentTintColor = NSColor.black.withAlphaComponent(0.65)
        button.setAccessibilityLabel("页面菜单")
        button.setAccessibilityIdentifier(InterfaceID.pageMenu)
        // An image-only button exposes its cell, not the view, to accessibility; see
        // NavigationHoldButton. Without this the menu is announced as "More".
        button.cell?.setAccessibilityLabel("页面菜单")
        button.cell?.setAccessibilityIdentifier(InterfaceID.pageMenu)
        button.toolTip = "页面菜单"
        button.target = button
        button.action = #selector(PageMenuButton.showPageMenu)
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = button
        button.menu = menu
        return button
    }

    func updateNSView(_ button: PageMenuButton, context: Context) {
        button.store = store
    }
}

private final class PageMenuButton: NSButton, NSMenuDelegate {
    weak var store: BrowserStore?

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        guard let store else { return }

        func add(_ ids: [BrowserCommandID], to menu: NSMenu, for tab: BrowserTab? = nil) {
            for id in ids {
                let command = BrowserCommands.definition(id)
                let item = command.menuItem(
                    in: store.state, target: self, action: #selector(runCommand(_:)), tab: tab,
                    featured: command.featuredMenu)
                item.representedObject = tab?.id
                item.isEnabled = store.canPerform(id, target: tab?.id)
                menu.addItem(item)
            }
        }

        let tab = store.selectedTab
        if let tab { add(BrowserCommands.linkCommands, to: menu, for: tab) }
        add([.tools], to: menu)
        menu.addItem(.separator())
        if let tab {
            add([.find, .websiteAutomation, .setCookies, .muteTab], to: menu, for: tab)
            let tools = NSMenu(title: "页面工具")
            tools.autoenablesItems = false
            let reload: BrowserCommandID =
                store.cachedActiveController?.loading == true ? .stopLoading : .reload
            add([reload, .reloadFromOrigin], to: tools, for: tab)
            tools.addItem(.separator())
            add([.zoomIn, .zoomOut, .zoomReset], to: tools, for: tab)
            tools.addItem(.separator())
            add([.capturePage, .printPage], to: tools, for: tab)
            menu.addItem(withTitle: tools.title, action: nil, keyEquivalent: "").submenu = tools
            menu.addItem(.separator())
            add(BrowserCommands.locationCommands(for: tab), to: menu, for: tab)
            add([.toggleSplitOrientation], to: menu, for: tab)
            menu.addItem(.separator())
        }
        add([.newTab], to: menu)
        if let tab { add([.closeTab], to: menu, for: tab) }
        add([.restore], to: menu)
        menu.addItem(.separator())
        add([.history, .downloads, .settings], to: menu)
    }

    @objc func runCommand(_ item: NSMenuItem) {
        guard let store, let id = item.browserCommand else { return }
        let tabID = item.representedObject as? UUID
        // A Space or split focus can change while AppKit is tracking the menu.
        if let tabID, tabID != store.selectedTab?.id { return }
        store.perform(id, target: tabID)
    }

    override func mouseDown(with event: NSEvent) { showPageMenu() }

    @objc func showPageMenu() {
        menu?.popUp(positioning: nil, at: NSPoint(x: bounds.maxX, y: -4), in: self)
    }
}

struct BrowserNavigationControls: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var session: BrowserSession
    var body: some View {
        HStack(spacing: 6) {
            NavigationHoldControl(store: store, session: session, kind: .back).frame(width: 22, height: 22)
            NavigationHoldControl(store: store, session: session, kind: .forward).frame(width: 22, height: 22)
            NavigationHoldControl(store: store, session: session, kind: .reload).frame(width: 22, height: 22)
        }
    }
}

/// A short click runs the command. Holding, right-clicking, or control-clicking opens the
/// rest of that control: the page's session history, or the other reload actions.
private struct NavigationHoldControl: NSViewRepresentable {
    var store: BrowserStore
    // Session identity stays constant while a new page gains its URL and navigation history.
    @ObservedObject var session: BrowserSession
    var kind: NavigationHoldButton.Kind

    func makeNSView(context: Context) -> NavigationHoldButton {
        let button = NavigationHoldButton(kind: kind)
        button.store = store
        button.session = session
        button.applyAppearance()
        return button
    }

    func updateNSView(_ button: NavigationHoldButton, context: Context) {
        button.kind = kind
        button.store = store
        button.session = session
        button.applyAppearance()
    }
}

private final class PageHistoryMarker: NSObject {
    let place: String
    let steps: Int
    init(place: String, steps: Int) {
        self.place = place
        self.steps = steps
    }
}

/// An image-only button exposes its cell as the accessibility element, so the view's own
/// `accessibilityPerformPress` was never reached and VoiceOver pressed the cell's default
/// instead, which posts mouse events and does not answer for them. The cell hands the press to
/// the view, so the result says whether the command was dispatched.
private final class NavigationHoldCell: NSButtonCell {
    override func accessibilityPerformPress() -> Bool {
        (controlView as? NavigationHoldButton)?.accessibilityPerformPress() ?? false
    }
}

final class NavigationHoldButton: NSButton, NSMenuDelegate {
    enum Kind { case back, forward, reload }
    var kind: Kind
    weak var store: BrowserStore?
    weak var session: BrowserSession?
    /// How many nearest entries the hold menu keeps on each side of the current page.
    var historyRadius = 10

    init(kind: Kind) {
        self.kind = kind
        super.init(frame: NSRect(x: 0, y: 0, width: 22, height: 22))
        cell = NavigationHoldCell(textCell: "")
        setButtonType(.momentaryChange)
        isBordered = false
        imageScaling = .scaleProportionallyDown
        imagePosition = .imageOnly
        refusesFirstResponder = true
        focusRingType = .none
        target = self
        action = #selector(performPrimary)
    }

    required init?(coder: NSCoder) {
        kind = .back
        super.init(coder: coder)
    }

    var holdMenu: NSMenu {
        if let menu { return menu }
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        self.menu = menu
        return menu
    }

    private var visibleCommand: BrowserCommandID {
        switch kind {
        case .back: return .back
        case .forward: return .forward
        case .reload: return session?.loading == true ? .stopLoading : .reload
        }
    }

    func applyAppearance() {
        let command = visibleCommand
        let definition = BrowserCommands.definition(command)
        image = NSImage(systemSymbolName: definition.icon.rawValue, accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 13, weight: .medium))
        contentTintColor = NSColor.black.withAlphaComponent(0.65)
        isEnabled = canRun(command)
        let detail = kind == .reload ? "长按选择重新载入方式" : "长按查看此页记录"
        toolTip = (store?.commandHelp(command) ?? definition.title) + " · " + detail
        setAccessibilityLabel(definition.title)
        setAccessibilityIdentifier(InterfaceID.command(command))
        // An image-only button exposes its cell, not the view, to accessibility. VoiceOver and the
        // checks that walk the accessibility tree read that cell, so it carries the name and the
        // identifier too; left alone it is announced as the symbol's English name ("Back").
        cell?.setAccessibilityLabel(definition.title)
        cell?.setAccessibilityIdentifier(InterfaceID.command(command))
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        if event.modifierFlags.contains(.control) {
            showHoldMenu()
            return
        }
        isHighlighted = true
        defer { isHighlighted = false }
        switch trackPress() {
        case .activate: performPrimary()
        case .menu: showHoldMenu()
        case .ignore: break
        }
    }

    override func rightMouseDown(with event: NSEvent) { showHoldMenu() }

    private var ownsPage: Bool {
        guard let session, !session.isDisposed, let store, session.store === store else { return false }
        return session.transient || session === store.cachedActiveController
    }

    private func canRun(_ command: BrowserCommandID) -> Bool {
        if let session, session.transient { return session.pageAction(command)?.enabled == true }
        return store?.canPerform(command) == true
    }

    private func run(_ command: BrowserCommandID) {
        guard ownsPage, canRun(command) else { return }
        if let session, session.transient { session.pageAction(command)?.perform() }
        else { store?.perform(command) }
    }

    override func accessibilityPerformPress() -> Bool {
        guard isEnabled, ownsPage else { return false }
        // Dispatched on the next turn, as the SwiftUI button here used to do. A press that lands
        // while the previous navigation is still provisional is declined by WebKit when it runs
        // inside the press itself.
        DispatchQueue.main.async { [weak self] in self?.performPrimary() }
        return true
    }

    @objc func performPrimary() {
        if isEnabled { run(visibleCommand) }
    }

    func showHoldMenu() {
        let menu = holdMenu
        menuNeedsUpdate(menu)
        guard menu.items.contains(where: \.isEnabled) else { return }
        menu.popUp(positioning: nil, at: NSPoint(x: bounds.minX, y: -4), in: self)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        switch kind {
        case .back, .forward: addHistory(to: menu)
        case .reload: addReloadChoices(to: menu)
        }
    }

    private func addHistory(to menu: NSMenu) {
        guard let session, !session.isDisposed else { return }
        for entry in visibleHistory(session.pageHistory()) {
            let item = NSMenuItem(
                title: entry.title, action: #selector(performHoldItem(_:)), keyEquivalent: "")
            item.target = self
            item.toolTip = entry.url.absoluteString
            item.isEnabled = entry.place != .current
            item.state = entry.place == .current ? .on : .off
            item.representedObject = PageHistoryMarker(place: entry.place.rawValue, steps: entry.steps)
            let identifier = InterfaceID.pageHistory(place: entry.place.rawValue, steps: entry.steps)
            item.identifier = NSUserInterfaceItemIdentifier(identifier)
            item.setAccessibilityIdentifier(identifier)
            menu.addItem(item)
        }
    }

    /// Keep the current document and the nearest pages on either side. Older rows stay reachable by jumping.
    private func visibleHistory(_ entries: [PageHistoryEntry]) -> [PageHistoryEntry] {
        let radius = historyRadius
        guard let current = entries.firstIndex(where: { $0.place == .current }) else {
            return Array(entries.prefix(radius))
        }
        let lower = max(entries.startIndex, current - radius)
        let upper = min(entries.endIndex, current + radius + 1)
        return Array(entries[lower..<upper])
    }

    private func addReloadChoices(to menu: NSMenu) {
        if session?.loading == true { addCommand(.stopLoading, to: menu) }
        addCommand(.reload, to: menu)
        addCommand(.reloadFromOrigin, to: menu)
    }

    private func addCommand(_ id: BrowserCommandID, to menu: NSMenu) {
        guard let store, canRun(id) else { return }
        menu.addItem(
            BrowserCommands.definition(id).menuItem(
                in: store.state, target: self, action: #selector(performHoldItem(_:))))
    }

    @objc func performHoldItem(_ item: NSMenuItem) {
        guard ownsPage, let session else { return }
        if let command = item.browserCommand {
            run(command)
            return
        }
        guard let marker = item.representedObject as? PageHistoryMarker,
            let place = PageHistoryEntry.Place(rawValue: marker.place)
        else { return }
        session.go(toHistory: place, steps: marker.steps)
    }

    private enum Press { case activate, menu, ignore }

    private func trackPress() -> Press {
        guard let window else { return .ignore }
        let deadline = Date(timeIntervalSinceNow: 0.4)
        while let next = window.nextEvent(
            matching: [.leftMouseUp, .leftMouseDragged], until: deadline, inMode: .eventTracking,
            dequeue: true)
        {
            if next.type == .leftMouseUp {
                return bounds.contains(convert(next.locationInWindow, from: nil)) ? .activate : .ignore
            }
        }
        return window.isVisible ? .menu : .ignore
    }
}

import AppKit
import ArcNativeBridge
import ArcReplicaCore
import ArcReplicaDesign
import AuthenticationServices
import CryptoKit
import Foundation
import Network
import Security
import SwiftUI
import WebKit

@MainActor enum RuntimeUIRunner {
    private final class WeakObject<T: AnyObject> {
        weak var value: T?
        init(_ value: T?) { self.value = value }
    }

    // SwiftUI and AppKit controls both expose these accessibility selectors.
    // An identifier match wins. Title, label and value remain the fallback.
    static func control(
        _ title: String, role: NSAccessibility.Role, in element: AnyObject, identifier: String? = nil
    ) -> AnyObject? {
        if let identifier,
            let identified = find(
                role: role, in: element,
                where: {
                    $0.accessibilityIdentifier?() == identifier
                })
        {
            return identified
        }
        return find(role: role, in: element) { candidate in
            let value: (() -> Any?)? = candidate.accessibilityValue
            return candidate.accessibilityLabel?() == title || candidate.accessibilityTitle?() == title
                || (role == .staticText && value?() as? String == title)
                || candidate.accessibilityIdentifier?() == title
        }
    }

    private static func find(
        role: NSAccessibility.Role, in element: AnyObject, where matches: (AnyObject) -> Bool
    ) -> AnyObject? {
        var seen = Set<ObjectIdentifier>()
        return find(role: role, in: element, where: matches, seen: &seen)
    }

    private static func find(
        role: NSAccessibility.Role, in element: AnyObject, where matches: (AnyObject) -> Bool,
        seen: inout Set<ObjectIdentifier>
    ) -> AnyObject? {
        if !seen.insert(ObjectIdentifier(element)).inserted { return nil }
        if element.accessibilityRole?() == role, matches(element) { return element }
        // A web view's accessibility children are the document. Searching them for a
        // sidebar button never reaches the chrome and can stall the whole check.
        let axRole = element.accessibilityRole?()?.rawValue
        if element is WKWebView || axRole == "AXWebArea" { return nil }
        for child in element.accessibilityChildren?() ?? [] {
            let childObject = child as AnyObject
            let childRole = childObject.accessibilityRole?()?.rawValue
            if childObject is WKWebView || childRole == "AXWebArea" { continue }
            if let match = find(role: role, in: childObject, where: matches, seen: &seen) { return match }
        }
        // A SwiftUI List exposes row proxies on its outline. The rendered controls live in its cells.
        if let table = element as? NSTableView {
            let rows = table.rows(in: table.visibleRect)
            for offset in 0..<rows.length {
                for column in table.tableColumns.indices {
                    if let cell = table.view(
                        atColumn: column, row: rows.location + offset, makeIfNecessary: false),
                        let match = find(role: role, in: cell, where: matches, seen: &seen)
                    {
                        return match
                    }
                }
            }
        }
        return nil
    }

    private static func buttonEnabled(_ title: String, identifier: String? = nil, in element: AnyObject)
        -> Bool?
    {
        control(title, role: .button, in: element, identifier: identifier)?.isAccessibilityEnabled?()
    }

    @discardableResult static func press(
        _ title: String, identifier: String? = nil, in window: NSWindow
    ) async -> Bool {
        guard
            await IntegrationRunner.waitFor({
                buttonEnabled(title, identifier: identifier, in: window) == true
            })
        else {
            print("Could not press button", identifier ?? title)
            return false
        }
        return control(title, role: .button, in: window, identifier: identifier)?.accessibilityPerformPress?()
            == true
    }

    /// Presses a sheet button, then waits until the sheet and the caller's message are both gone.
    /// AppKit may report `false` from the button even after the action has already dismissed the sheet.
    static func dismissSheet(_ title: String, in window: NSWindow, cleared: @escaping () -> Bool) async
        -> Bool
    {
        guard let sheet = window.attachedSheet, control(title, role: .button, in: sheet) != nil else {
            return false
        }
        _ = await press(title, in: sheet)
        return await IntegrationRunner.waitFor { window.attachedSheet == nil && cleared() }
    }

    private static func hittable(_ title: String, in window: NSWindow) -> Bool {
        hittableButtonPoint(title, in: window) != nil
    }

    static func hittableButtonPoint(_ title: String, in window: NSWindow) -> NSPoint? {
        guard let frame = control(title, role: .button, in: window)?.accessibilityFrame?(), !frame.isEmpty
        else { return nil }
        let center = NSPoint(x: frame.midX, y: frame.midY)
        guard let hit = window.contentView?.accessibilityHitTest(center) as AnyObject? else { return nil }
        if hit.accessibilityLabel?() == title || hit.accessibilityTitle?() == title {
            return window.convertPoint(fromScreen: center)
        }
        // With「键盘导航」on, SwiftUI lays a focus-ring view over each button. The hit then stops
        // at the row's own container, which still has that button somewhere inside: the row was hit.
        var seen = Set<ObjectIdentifier>()
        func listed(_ element: AnyObject, _ depth: Int) -> Bool {
            guard depth < 5, seen.insert(ObjectIdentifier(element)).inserted,
                element.accessibilityFrame?().contains(center) == true
            else { return false }
            if element.accessibilityLabel?() == title || element.accessibilityTitle?() == title {
                return true
            }
            return (element.accessibilityChildren?() ?? []).contains { listed($0 as AnyObject, depth + 1) }
        }
        return listed(hit, 0) ? window.convertPoint(fromScreen: center) : nil
    }

    /// Find the visible sidebar even when its rows all fit. An overflowing left-hand list is the fallback.
    private static func sidebarScroll(in window: NSWindow) -> NSScrollView? {
        guard let root = window.contentView else { return nil }
        var identified: NSScrollView?
        var geometric: NSScrollView?
        func walk(_ view: NSView) {
            guard !view.isHidden else { return }
            if let scroll = view as? NSScrollView {
                if scroll.accessibilityIdentifier() == InterfaceID.sidebarScroll { identified = scroll }
                let frame = scroll.convert(scroll.bounds, to: nil)
                let overflow =
                    (scroll.documentView?.frame.height ?? 0) - scroll.contentView.bounds.height
                if frame.maxX <= 360, overflow > 80 { geometric = scroll }
            }
            for child in view.subviews { walk(child) }
        }
        walk(root)
        return identified ?? geometric
    }

    private static func scrollOverflow(_ scroll: NSScrollView) -> CGFloat {
        guard let document = scroll.documentView else { return 0 }
        return document.frame.height - scroll.contentView.bounds.height
    }

    private static func scrollIsAtBottom(_ scroll: NSScrollView) -> Bool {
        guard let document = scroll.documentView else { return false }
        let overflow = scrollOverflow(scroll)
        guard overflow > 80 else { return false }
        let target = document.isFlipped ? document.frame.minY + overflow : document.frame.minY
        return abs(scroll.contentView.bounds.origin.y - target) <= 8
    }

    private static func scrollIsInMiddle(_ scroll: NSScrollView) -> Bool {
        guard let document = scroll.documentView else { return false }
        let overflow = scrollOverflow(scroll)
        guard overflow > 80 else { return false }
        let middle = document.frame.minY + overflow / 2
        return abs(scroll.contentView.bounds.origin.y - middle) <= 8
    }

    private static func scrollToFraction(_ scroll: NSScrollView, _ fraction: CGFloat) {
        guard let document = scroll.documentView else { return }
        let overflow = max(0, scrollOverflow(scroll))
        let y =
            document.isFlipped
            ? document.frame.minY + overflow * fraction : document.frame.minY + overflow * (1 - fraction)
        scroll.contentView.scroll(to: NSPoint(x: scroll.contentView.bounds.origin.x, y: y))
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    private static func describeScroll(_ scroll: NSScrollView?) -> String {
        guard let scroll, let document = scroll.documentView else { return "missing" }
        return
            "origin=\(scroll.contentView.bounds.origin.y) overflow=\(scrollOverflow(scroll)) flipped=\(document.isFlipped) float=\(scroll.verticalScroller?.floatValue ?? -1)"
    }

    /// Holds until `probe` stays true across several draws, so a one-frame pin does not count.
    private static func holds(_ probe: () -> Bool, draws: Int = 8) async -> Bool {
        for _ in 0..<draws {
            if !probe() { return false }
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
        return probe()
    }

    static func clickButton(_ title: String, in window: NSWindow) async -> Bool {
        guard
            await IntegrationRunner.waitFor({
                buttonEnabled(title, in: window) == true && hittable(title, in: window)
            }),
            let button = control(title, role: .button, in: window),
            let frame = button.accessibilityFrame?()
        else { return false }
        guard frame.width > 16, frame.height > 0 else { return false }
        // Hit the padding outside the glyph, not just the center of the button.
        let point = window.convertPoint(fromScreen: NSPoint(x: frame.minX + 4, y: frame.midY))
        func post(_ type: NSEvent.EventType, at location: NSPoint) -> Bool {
            guard let event = IntegrationRunner.mouseEvent(type, at: location, in: window) else {
                return false
            }
            NSApp.postEvent(event, atStart: false)
            return true
        }
        // Release inside the same button after a small movement, not a stationary down/up pair.
        let release = NSPoint(x: point.x + 2, y: point.y + 1)
        guard post(.leftMouseDown, at: point) else { return false }
        try? await Task.sleep(for: .milliseconds(100))
        guard post(.leftMouseDragged, at: release) else { return false }
        try? await Task.sleep(for: .milliseconds(20))
        guard post(.leftMouseUp, at: release) else { return false }
        return true
    }

    static func addPassword(for address: String, store: BrowserStore, window: NSWindow) async -> Bool {
        guard store.perform(.passwords) else { return false }
        defer { store.library = nil }
        let add = "新增登录…"
        guard
            await IntegrationRunner.waitFor({
                window.attachedSheet.flatMap { buttonEnabled(add, in: $0) } == true
            }),
            let library = window.attachedSheet,
            let addButton = control(add, role: .button, in: library)
        else { return false }
        _ = addButton.accessibilityPerformPress?()
        guard
            await IntegrationRunner.waitFor({
                NSApp.keyWindow.flatMap { buttonEnabled("生成", in: $0) } == true
            }),
            let editor = NSApp.keyWindow,
            let site = control("站点地址", role: .textField, in: editor),
            let generate = control("生成", role: .button, in: editor)
        else { return false }
        site.setAccessibilityValue?(address)
        _ = generate.accessibilityPerformPress?()
        guard await clickButton("保存", in: editor) else { return false }
        return await IntegrationRunner.waitFor { NSApp.keyWindow !== editor }
    }

    /// `find` needs a role. A combined heading is whatever SwiftUI makes of two Texts, so this
    /// one matches on the identifier alone and walks the same tree, visible table cells included.
    private static func identified(_ identifier: String, in root: AnyObject) -> AnyObject? {
        var seen = Set<ObjectIdentifier>()
        func search(_ element: AnyObject) -> AnyObject? {
            if !seen.insert(ObjectIdentifier(element)).inserted { return nil }
            if element.accessibilityIdentifier?() == identifier { return element }
            let axRole = element.accessibilityRole?()?.rawValue
            if element is WKWebView || axRole == "AXWebArea" { return nil }
            for child in element.accessibilityChildren?() ?? [] {
                if let found = search(child as AnyObject) { return found }
            }
            if let table = element as? NSTableView {
                let rows = table.rows(in: table.visibleRect)
                for offset in 0..<rows.length {
                    for column in table.tableColumns.indices {
                        if let cell = table.view(
                            atColumn: column, row: rows.location + offset, makeIfNecessary: false),
                            let found = search(cell)
                        {
                            return found
                        }
                    }
                }
            }
            return nil
        }
        return search(root)
    }

    /// The settings outline is a table of contents over one form. It has to list every chapter,
    /// say what each one acts on, and bring a chapter into view when it is chosen.
    static func checkSettingsOutline(in sheet: NSWindow, check: (String, Bool) -> Void) async {
        func chapter(_ category: SettingsCategory) -> AnyObject? {
            control("", role: .button, in: sheet, identifier: InterfaceID.settingsCategory(category))
        }
        func heading(_ category: SettingsCategory) -> AnyObject? {
            identified(InterfaceID.settingsHeading(category), in: sheet)
        }
        /// `accessibilityFrame` and `NSWindow` both use AppKit's screen coordinates.
        func onScreen(_ element: AnyObject?) -> Bool {
            guard let frame = element?.accessibilityFrame?() else { return false }
            // `accessibilityFrame` reports AppKit screen coordinates. The content rectangle is in
            // window coordinates, so it moves by the window's own screen position, once.
            let visible = sheet.contentLayoutRect.offsetBy(dx: sheet.frame.minX, dy: sheet.frame.minY)
            return visible.contains(frame)
        }
        check(
            "Settings lists every chapter in its outline",
            SettingsCategory.all.allSatisfy { chapter($0) != nil })
        check(
            "A settings chapter heading names the scope it changes",
            heading(.privacy)?.accessibilityLabel?()?.contains("只影响 Profile") == true)
        guard chapter(.privacy)?.accessibilityPerformPress?() == true else {
            check("Choosing a chapter scrolls the settings form to it", false)
            return
        }
        let headingArrived = await IntegrationRunner.waitFor { onScreen(heading(.privacy)) }
        let controlsArrived = await IntegrationRunner.waitFor {
            onScreen(control("清除所选数据", role: .button, in: sheet))
        }
        check("Choosing a chapter scrolls its heading into view", headingArrived)
        check("The chapter's first controls come into view with it", controlsArrived)
        _ = chapter(.general)?.accessibilityPerformPress?()
        let returned = await IntegrationRunner.waitFor { onScreen(heading(.general)) }
        check("Choosing the first chapter returns to the top of the settings", returned)
    }

    static func clearBrowsingDataInSettings(store: BrowserStore, window: NSWindow) async -> Bool {
        guard store.perform(.settings) else { return false }
        defer {
            store.message = nil
            store.library = nil
        }
        let title = "清除所选数据"
        guard
            await IntegrationRunner.waitFor({
                window.attachedSheet.flatMap { buttonEnabled(title, in: $0) } == true
            }),
            let sheet = window.attachedSheet, let button = control(title, role: .button, in: sheet)
        else { return false }
        // The button opens an app-modal NSAlert. A timer on the modal run-loop modes
        // has to press「清除」; waiting until accessibilityPerformPress returns deadlocks.
        let timer = Timer(timeInterval: 0.05, repeats: true) { timer in
            MainActor.assumeIsolated {
                guard let modal = NSApp.modalWindow,
                    let press = control("清除", role: .button, in: modal)?.accessibilityPerformPress
                else { return }
                timer.invalidate()
                _ = press()
            }
        }
        for mode in [RunLoop.Mode.common, .modalPanel, .eventTracking] {
            RunLoop.main.add(timer, forMode: mode)
        }
        _ = button.accessibilityPerformPress?()
        timer.invalidate()
        return await IntegrationRunner.waitFor { store.message == "已清除当前 Profile 的所选浏览数据。" }
    }

    private static func checkToolbarAddresses(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let address = BrowserCommands.definition(.address).title
        let copy = BrowserCommands.definition(.copyLink).title
        let edit = BrowserCommands.definition(.editAddress).title
        let url = "https://toolbar.example.test/folder/page?query=full#section"
        let space = store.state.currentSpace
        let tab = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "Toolbar copy fixture", url: url)
        let previousTab = store.selectedTab?.id
        store.change {
            $0.tabs.append(tab)
            $0.select(tab.id)
        }
        defer {
            store.change {
                $0.remove(tab.id)
                if let previousTab { $0.select(previousTab) }
            }
        }

        func adjacent(_ left: String, _ right: String) async -> Bool {
            await IntegrationRunner.waitFor {
                guard let leftFrame = control(left, role: .button, in: window)?.accessibilityFrame?(),
                    let rightFrame = control(right, role: .button, in: window)?.accessibilityFrame?()
                else { return false }
                let gap = rightFrame.minX - leftFrame.maxX
                return (0...8).contains(gap) && abs(rightFrame.midY - leftFrame.midY) < 1
            }
        }
        check("Copy button is immediately to the right of the address bar", await adjacent(address, copy))
        check("Edit button is immediately to the right of Copy", await adjacent(copy, edit))

        let copied = await verifyCopy(matching: url) { await clickButton(copy, in: window) }
        check("Clicking the toolbar button copies the complete selected URL", copied)
    }

    /// Compares the clipboard against an expected string so both the plain and Markdown forms of
    /// the copy commands can reuse the same guarded read.
    private static func verifyCopy(matching expected: String, using activate: () async -> Bool)
        async -> Bool
    {
        let pasteboard = NSPasteboard.general
        let originalItems = (pasteboard.pasteboardItems ?? []).map { original in
            let item = NSPasteboardItem()
            for type in original.types {
                if let data = original.data(forType: type) { item.setData(data, forType: type) }
            }
            return item
        }
        let originalChange = pasteboard.changeCount
        guard await activate(),
            await IntegrationRunner.waitFor({
                pasteboard.changeCount != originalChange && pasteboard.string(forType: .string) == expected
            })
        else { return false }
        if pasteboard.string(forType: .string) == expected {
            pasteboard.clearContents()
            if !originalItems.isEmpty { pasteboard.writeObjects(originalItems) }
        }
        return true
    }

    static func firstMatch<T>(in root: NSView?, _ match: (NSView) -> T?) -> T? {
        guard let root else { return nil }
        if let result = match(root) { return result }
        for child in root.subviews {
            if let result = firstMatch(in: child, match) { return result }
        }
        return nil
    }

    private static func openPageMenu(in window: NSWindow) -> NSMenu? {
        guard
            let button: NSButton = firstMatch(
                in: window.contentView,
                { view in
                    guard let button = view as? NSButton, button.accessibilityLabel() == "页面菜单" else {
                        return nil
                    }
                    return button
                }), let menu = button.menu
        else { return nil }
        let point = button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
        guard let down = IntegrationRunner.mouseEvent(.leftMouseDown, at: point, in: window),
            let up = IntegrationRunner.mouseEvent(
                .leftMouseUp, at: point, in: window, timestamp: down.timestamp)
        else { return nil }
        var didOpen = false
        let observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: menu, queue: .main
        ) { _ in
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                MainActor.assumeIsolated {
                    didOpen = true
                    button.menu?.cancelTrackingWithoutAnimation()
                }
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        window.makeKeyAndOrderFront(nil)
        NSApp.postEvent(up, atStart: true)
        window.sendEvent(down)
        return didOpen ? menu : nil
    }

    /// Opens the menu a long press would. Right-click uses that same menu, so the check does not wait out the hold.
    static func openNavigationHoldMenu(_ identifier: String, in window: NSWindow) -> NSMenu? {
        guard
            let button: NavigationHoldButton = firstMatch(
                in: window.contentView,
                { view in
                    guard let button = view as? NavigationHoldButton,
                        button.accessibilityIdentifier() == identifier
                    else { return nil }
                    return button
                })
        else { return nil }
        let menu = button.holdMenu
        let point = button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
        guard let down = IntegrationRunner.mouseEvent(.rightMouseDown, at: point, in: window) else {
            return nil
        }
        var didOpen = false
        let observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: menu, queue: .main
        ) { _ in
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                MainActor.assumeIsolated {
                    didOpen = true
                    menu.cancelTrackingWithoutAnimation()
                }
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        window.makeKeyAndOrderFront(nil)
        button.rightMouseDown(with: down)
        return didOpen ? menu : nil
    }

    static func performNavigationHoldItem(_ identifier: String, in menu: NSMenu?) -> Bool {
        guard let menu,
            let index = menu.items.firstIndex(where: { item in
                item.isEnabled
                    && (item.accessibilityIdentifier() == identifier
                        || item.identifier?.rawValue == identifier)
            })
        else { return false }
        menu.performActionForItem(at: index)
        return true
    }

    /// Presses the custom row while the menu is tracking. `performActionForItem` skips the view,
    /// so it cannot tell that AppKit never sends the action for a chip row.
    private static func clickFeatured(_ command: BrowserCommandID, in window: NSWindow) -> Bool {
        guard
            let button: NSButton = firstMatch(
                in: window.contentView,
                { view in
                    guard let button = view as? NSButton, button.accessibilityLabel() == "页面菜单" else {
                        return nil
                    }
                    return button
                }), let menu = button.menu
        else { return false }
        let point = button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: nil)
        guard let down = IntegrationRunner.mouseEvent(.leftMouseDown, at: point, in: window),
            let up = IntegrationRunner.mouseEvent(
                .leftMouseUp, at: point, in: window, timestamp: down.timestamp)
        else { return false }
        var delivered = false
        let observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: menu, queue: .main
        ) { _ in
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                MainActor.assumeIsolated {
                    defer { button.menu?.cancelTrackingWithoutAnimation() }
                    let item = button.menu?.items.first { $0.browserCommand == command && $0.isEnabled }
                    delivered = clickFeaturedRow(item)
                }
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        window.makeKeyAndOrderFront(nil)
        NSApp.postEvent(up, atStart: true)
        window.sendEvent(down)
        return delivered
    }

    static func clickFeaturedRow(_ item: NSMenuItem?) -> Bool {
        guard let item, item.isEnabled, let row = item.view as? FeaturedMenuRow else { return false }
        let location = row.convert(NSPoint(x: row.bounds.midX, y: row.bounds.midY), to: nil)
        guard let event = IntegrationRunner.mouseEvent(.leftMouseUp, at: location, in: row.window)
        else { return false }
        row.mouseUp(with: event)
        return true
    }

    private static func activate(_ command: BrowserCommandID, in menu: NSMenu?) -> Bool {
        guard let menu,
            let index = menu.items.firstIndex(where: { $0.browserCommand == command && $0.isEnabled })
        else { return false }
        menu.performActionForItem(at: index)
        return true
    }

    private static func qrImageView(in window: NSWindow) -> NSImageView? {
        let label = BrowserCommands.definition(.pageQR).title
        return firstMatch(in: window.contentView) { view in
            guard let image = view as? NSImageView, image.accessibilityLabel() == label else { return nil }
            return image
        }
    }

    private static func checkWebsiteAutomation(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let previous = store.selectedTab?.id
        let url = URL(string: "https://imanufacture.dingtalk.com/index3?corpId=fixture#/dictionary")!
        guard let id = store.open(url.absoluteString), let tab = store.tab(id),
            let page = store.controller(tab) as? WebController
        else {
            throw StateError.invalid("Missing automation fixture tab")
        }
        let address = url.absoluteString
        let notesURL = URL(string: "https://forms.example.test/notes")!
        let originalRules = store.readIndex.profiles[tab.profileID]?.websiteFillRules
        defer {
            store.websiteAutomation = nil
            store.change { state in
                state.remove(id)
                if let index = state.profiles.firstIndex(where: { $0.id == tab.profileID }) {
                    state.profiles[index].websiteFillRules = originalRules
                }
                if let previous { state.select(previous) }
            }
        }
        let headless = ArcReplicaApplication.checkingHeadlessRuntime
        if headless, let root = window.contentView {
            page.renderView.frame = root.bounds
            root.addSubview(page.renderView)
        }
        defer { if headless { page.renderView.removeFromSuperview() } }
        let html = """
            <form><label>key<input role="combobox" id="options" placeholder="请选择"></label>
            <label for="filter">key</label><input id="filter" placeholder="请输入">
            <button type="submit">搜索</button></form>
            <input type="search" id="tableSearch" placeholder="请搜索">
            <script>
            window.edits = []; window.submits = 0;
            for (const type of ['input','change']) document.addEventListener(type, e => edits.push([type,e.target.id]));
            document.querySelector('form').onsubmit = e => { e.preventDefault(); submits++; };
            </script>
            """
        try await IntegrationRunner.navigation(page) { page.web.loadHTMLString(html, baseURL: url) }
        func editor() async -> NSWindow? {
            guard clickFeatured(.websiteAutomation, in: window),
                await IntegrationRunner.waitFor({
                    window.attachedSheet.map { buttonEnabled("保存并运行", in: $0) != nil } == true
                })
            else { return nil }
            return window.attachedSheet
        }
        if headless {
            guard store.perform(.websiteAutomation), let draft = store.websiteAutomation else {
                throw StateError.invalid("Missing dictionary draft")
            }
            check("The dictionary preset stays unsaved and inactive until confirmed",
                  draft.savedRule == nil && draft.preparedRule == WebsiteFillRule.suggestion(for: url)
                      && page.websiteAutomationTask == nil)
            draft.save(run: true, in: store)
        } else {
            guard let sheet = await editor() else {
                check("The page menu opens the website automation editor with a dictionary preset", false)
                return
            }
            let key = control("目标输入框", role: .textField, in: sheet) as? NSAccessibilityProtocol
            let text = control("固定文本", role: .textField, in: sheet) as? NSAccessibilityProtocol
            check(
                "The page menu opens the website automation editor with a dictionary preset",
                key?.accessibilityValue() as? String == "key"
                    && text?.accessibilityValue() as? String == "aflow_domain_config_path")
            _ = await press("保存并运行", in: sheet)
        }
        let filled = await IntegrationRunner.waitForDocument(
            """
            filter.value === 'aflow_domain_config_path' && options.value === '' && tableSearch.value === ''
            && submits === 0 && JSON.stringify(edits) === '[["input","filter"],["change","filter"]]'
            """, in: page.web)
        let saved = await IntegrationRunner.waitFor {
            store.websiteAutomation == nil && window.attachedSheet == nil && page.websiteFillRule(at: address) != nil
        }
        check(
            "Saving fills only the dictionary text filter and delivers both editing events without submitting",
            filled && saved)
        guard let rule = page.websiteFillRule(at: address) else { return }

        let notes = "<label for='notes'>工作备注</label><textarea id='notes'></textarea>"
        // Loading HTML at the very same fragment can stay in the old document in WebKit.
        // Visit the second page first, just as the window check does.
        try await IntegrationRunner.navigation(page) { page.web.loadHTMLString(notes, baseURL: notesURL) }
        let hasNotes = await IntegrationRunner.waitForDocument(
            "!!document.querySelector('textarea#notes')", in: page.web)
        if headless {
            check("Leaving the dictionary opens a different document and clears its schedule",
                  hasNotes && page.websiteAutomationAddress == notesURL.absoluteString && page.scheduledAutomationAddress == nil)
            let flushed = await store.saveNow()
            let disk = try store.repository.load()
            check("Save and Run persists the enabled dictionary rule for this Profile and full address",
                  flushed && rule.onVisit && disk?.profiles.first { $0.id == tab.profileID }?.websiteFillRules?[address] == rule)
            try await checkWebsiteRevisit(page: page, url: url, rule: rule, check: check)
            guard store.perform(.websiteAutomation), let reopened = store.websiteAutomation else {
                throw StateError.invalid("Missing saved dictionary rule")
            }
            let removed = reopened.savedRule == rule && reopened.persist(nil, in: store)
            store.websiteAutomation = nil
            try await IntegrationRunner.navigation(page) { page.web.loadHTMLString(notes, baseURL: notesURL) }
            try await IntegrationRunner.navigation(page) { page.web.loadHTMLString(html, baseURL: url) }
            let empty = await IntegrationRunner.waitForDocument("filter.value === '' && edits.length === 0", in: page.web)
            check("Deleting the last rule leaves a preset inactive on reload",
                  removed && empty && page.websiteAutomationTask == nil
                      && store.readIndex.profiles[tab.profileID]?.websiteFillRules == [:])
            return
        }

        let custom = "核对 'key' & <value>"
        if hasNotes, let sheet = await editor() {
            let entered = await enterText(
                custom, field: control("固定文本", role: .textField, in: sheet), in: sheet)
            _ = control("再次打开此页时自动运行", role: .checkBox, in: sheet)?.accessibilityPerformPress?()
            _ = await press("保存并运行", in: sheet)
            let savedNotes = await IntegrationRunner.waitFor {
                window.attachedSheet == nil
                    && page.websiteFillRule(at: notesURL.absoluteString)?.onVisit == false
            }
            let text =
                await invokeWebScript(on: page.web, "return notes.value", contentWorld: .page) as? String
            check(
                "A second site can save its own text and field as a manual-only rule",
                entered && savedNotes && text == custom)
        } else {
            check("A second site can save its own text and field as a manual-only rule", false)
        }

        try await checkWebsiteRevisit(page: page, url: url, rule: rule, check: check)
        if let sheet = await editor() { _ = await press("删除规则", in: sheet) }
        let deleted = await IntegrationRunner.waitFor {
            window.attachedSheet == nil && page.websiteFillRule(at: address) == nil
        }
        check("The website automation menu can remove its saved rule", deleted)
        page.web.loadHTMLString(notes, baseURL: notesURL)
        let manual = await IntegrationRunner.waitForDocument(
            "document.querySelector('#notes')?.value === ''", in: page.web)
        check(
            "A manual-only website rule leaves a revisited page empty",
            manual && page.websiteFillRule(at: notesURL.absoluteString)?.onVisit == false
                && page.scheduledAutomationAddress == nil)
        try await checkWebsiteSteps(page: page, url: url, window: window, editor: editor, check: check)
    }

    private static func checkWebsiteRevisit(
        page: WebController, url: URL, rule: WebsiteFillRule, check: (String, Bool) -> Void
    ) async throws {
        let address = url.absoluteString
        // Trigger a new document and mount the control after WebKit's didFinish.
        let delayed = """
            <div id="form"></div><script>
            setTimeout(() => { document.querySelector('#form').innerHTML = '<label>key<input id="late"></label>'; }, 400);
            </script>
            """
        try await IntegrationRunner.navigation(page) { page.web.loadHTMLString(delayed, baseURL: url) }
        let late = await IntegrationRunner.waitForDocument(
            "document.querySelector('#late')?.value === 'aflow_domain_config_path'", in: page.web)
        check("Reopening the page automatically fills a delayed SPA field", late)
        _ = await invokeWebScript(
            on: page.web, "location.hash = '/other'; late.value = ''; void 0", contentWorld: .page)
        _ = await IntegrationRunner.waitFor { page.websiteAutomationAddress != address }
        let stale = await page.performWebsiteStep(rule.steps[0], at: address, automatic: false)
        let blank = await IntegrationRunner.waitForDocument("late.value === ''", in: page.web)
        check("Leaving the dictionary route invalidates the old fill action", stale == .unavailable && blank)
        _ = await invokeWebScript(
            on: page.web, "location.hash = '/dictionary'; void 0", contentWorld: .page)
        let returned = await IntegrationRunner.waitForDocument(
            "late.value === 'aflow_domain_config_path'", in: page.web)
        check("Returning to the matching hash route runs the saved rule without a reload", returned)
        _ = await invokeWebScript(on: page.web, "late.value = 'typed'; void 0", contentWorld: .page)
        let occupied = await page.performWebsiteStep(rule.steps[0], at: address, automatic: true)
        _ = await invokeWebScript(
            on: page.web, "late.parentElement.after(late.parentElement.cloneNode(true)); void 0",
            contentWorld: .page)
        let ambiguous = await page.performWebsiteStep(rule.steps[0], at: address, automatic: false)
        let preserved = await IntegrationRunner.waitForDocument(
            "document.querySelector('input').value === 'typed'", in: page.web)
        check(
            "Website automation preserves existing input and refuses ambiguous labels",
            occupied == .occupied && ambiguous == .ambiguous && preserved)
    }

    private static func checkWebsiteSteps(
        page: WebController, url: URL, window: NSWindow, editor: () async -> NSWindow?,
        check: (String, Bool) -> Void
    ) async throws {
        let html = """
            <form><label>key<input id="filter"></label><button id="search" disabled>搜索</button></form>
            <p hidden id="results">结果</p><span id="caption">展开结果</span>
            <div role="button" aria-disabled="true" aria-labelledby="caption" id="details">›</div>
            <button type="button" class="more">更多</button><button type="button" class="more">更多</button>
            <script>
            window.submissions = []; window.expansions = []; window.holdResults = false;
            filter.oninput = () => setTimeout(() => search.disabled = false, 350);
            document.querySelector('form').onsubmit = e => {
              e.preventDefault(); submissions.push(filter.value);
              if (!holdResults) setTimeout(() => { results.hidden = false; details.removeAttribute('aria-disabled'); }, 450);
            };
            details.onclick = () => expansions.push(!results.hidden);
            document.querySelectorAll('.more').forEach(b => b.onclick = () => expansions.push('unexpected'));
            </script>
            """
        try await IntegrationRunner.navigation(page) { page.web.loadHTMLString(html, baseURL: url) }
        let address = url.absoluteString
        let choices = await page.websiteControlChoices(for: .click, at: address)
        let disabled = await page.performWebsiteStep(
            .init(.click, target: "搜索"), at: address, automatic: false)
        let ariaDisabled = await page.performWebsiteStep(
            .init(.click, target: "展开结果"), at: address, automatic: false)
        let ambiguous = await page.performWebsiteStep(
            .init(.click, target: "更多"), at: address, automatic: false)
        check(
            "Button discovery includes disabled controls, ARIA names and unique choices for duplicate labels",
            disabled == .disabled && ariaDisabled == .disabled && ambiguous == .ambiguous
                && choices.contains { $0.id == "展开结果" }
                && Set(choices.filter { $0.title.hasPrefix("更多") }.map(\.id)).count == 2)
        guard let sheet = await editor() else { throw StateError.invalid("Missing workflow editor") }
        func setTarget(_ name: String, step: Int, in sheet: NSWindow) async -> Bool {
            let field = "website-target-\(step)"
            guard await IntegrationRunner.waitFor({ control(field, role: .textField, in: sheet) != nil })
            else { return false }
            return await enterText(name, field: control(field, role: .textField, in: sheet), in: sheet)
        }
        _ = await press("添加等待元素出现步骤", in: sheet)
        let waited = await setTarget("#results", step: 2, in: sheet)
        check("A wait step accepts a CSS target in the native editor", waited)
        _ = await press("添加点击按钮步骤", in: sheet)
        let picked = await choose("搜索", from: "website-picker-3", in: sheet) {
            let input = control("website-target-3", role: .textField, in: sheet) as? NSAccessibilityProtocol
            return input?.accessibilityValue() as? String == "搜索"
        }
        check("The native page chooser sets the named search button on its step", picked)
        _ = await press("上移第 3 步", in: sheet)
        _ = await press("添加点击按钮步骤", in: sheet)
        let last = await setTarget("展开结果", step: 4, in: sheet)
        _ = await press("添加填写输入框步骤", in: sheet)
        let incomplete = await IntegrationRunner.waitFor { buttonEnabled("仅保存", in: sheet) == false }
        _ = await press("移除第 5 步", in: sheet)
        _ = await press("仅保存", in: sheet)
        let rule = WebsiteFillRule(steps: [
            .init(.fill, target: "key", text: "aflow_domain_config_path"), .init(.click, target: "搜索"),
            .init(.waitForElement, target: "#results"), .init(.click, target: "展开结果"),
        ])
        let saved = await IntegrationRunner.waitFor {
            window.attachedSheet == nil && page.websiteFillRule(at: address) == rule
        }
        let untouched = await IntegrationRunner.waitForDocument(
            "filter.value === '' && !submissions.length", in: page.web)
        check(
            "The editor adds, picks, reorders and removes steps and can save without running",
            waited && picked && last && incomplete && saved && untouched)
        guard saved, let reopened = await editor() else { return }
        _ = await press("保存并运行", in: reopened)
        let ran = await IntegrationRunner.waitForDocument(
            """
            JSON.stringify(submissions) === '["aflow_domain_config_path"]' && JSON.stringify(expansions) === '[true]'
            """, in: page.web)
        let closed = await IntegrationRunner.waitFor { window.attachedSheet == nil }
        check(
            "A manual run waits for an enabled search and visible results and clicks each control once",
            ran && closed)

        func away() async throws {
            _ = await invokeWebScript(on: page.web, "location.hash = '/other'; void 0", contentWorld: .page)
            _ = await IntegrationRunner.waitFor {
                page.websiteAutomationAddress != address && page.scheduledAutomationAddress == nil
            }
        }
        func revisit(_ setup: String) async throws {
            _ = await invokeWebScript(
                on: page.web, setup + "; location.hash = '/dictionary'; void 0", contentWorld: .page)
            _ = await IntegrationRunner.waitFor {
                page.scheduledAutomationAddress == address && page.websiteAutomationTask != nil
            }
        }
        try await away()
        try await revisit("filter.value = 'typed'")
        let occupied = await page.websiteAutomationTask?.value
        let preserved = await IntegrationRunner.waitForDocument(
            "filter.value === 'typed' && submissions.length === 1", in: page.web)
        check(
            "An occupied field stops subsequent automatic clicks",
            occupied?.index == 0 && occupied?.reason == .occupied && preserved)

        try await away()
        try await revisit(
            "filter.value = ''; search.disabled = true; results.hidden = true; holdResults = true")
        let waiting = page.websiteAutomationTask
        let clicked = await IntegrationRunner.waitForDocument("submissions.length === 2", in: page.web)
        page.scheduleWebsiteAutomation()
        try await away()
        _ = await invokeWebScript(on: page.web, "results.hidden = false; void 0", contentWorld: .page)
        let stopped = await waiting?.value
        let once = await IntegrationRunner.waitForDocument(
            "submissions.length === 2 && expansions.length === 1", in: page.web)
        check(
            "Leaving a route during a wait cancels later steps without replaying a previous click",
            clicked && stopped?.reason == .unavailable && once)

        guard let source = page.websiteAutomationAddress, let clickOnly = await editor() else {
            throw StateError.invalid("Missing click-only workflow editor")
        }
        _ = await invokeWebScript(
            on: page.web, "details.onclick = () => location.hash = '/done'; void 0", contentWorld: .page)
        _ = await press("移除第 1 步", in: clickOnly)
        _ = await press("添加点击按钮步骤", in: clickOnly)
        _ = await setTarget("更多", step: 1, in: clickOnly)
        _ = await press("保存并运行", in: clickOnly)
        let failedStep = await IntegrationRunner.waitFor {
            control(
                "规则已保存。第 1 步「点击按钮」已停止。找到多个目标，请从页面选择具体控件或填写唯一的选择器。",
                role: .staticText, in: clickOnly) != nil
        }
        let noExtraClick = await IntegrationRunner.waitForDocument("expansions.length === 1", in: page.web)
        check(
            "An ambiguous click names the failed step and leaves the workflow open for correction",
            failedStep && noExtraClick)
        _ = await choose("展开结果", from: "website-picker-1", in: clickOnly) {
            let field = control("目标按钮", role: .textField, in: clickOnly) as? NSAccessibilityProtocol
            return field?.accessibilityValue() as? String == "展开结果"
        }
        _ = await press("保存并运行", in: clickOnly)
        let navigated = await IntegrationRunner.waitFor {
            page.web.url?.fragment == "/done" && window.attachedSheet == nil
        }
        check(
            "A click-only workflow is saved on the source route before its button navigates",
            navigated && page.websiteFillRule(at: source)?.steps == [.init(.click, target: "展开结果")])
    }

    private static func checkPageQR(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let ascii = "https://qr.example.test/folder/page?query=full#section"
        let unicode = "https://qr.example.test/路径?q=完整#片段"
        let asciiImage = PageQRCode.image(for: ascii)
        let unicodeImage = PageQRCode.image(for: unicode)
        check(
            "A page QR code decodes to the complete URL",
            asciiImage.flatMap { PageQRCode.payload(in: $0) } == ascii
                && unicodeImage.flatMap { PageQRCode.payload(in: $0) } == unicode)
        let oversized = "https://qr.example.test/" + String(repeating: "a", count: PageQRCode.maximumBytes)
        check(
            "A page QR code refuses text that cannot fit one symbol",
            PageQRCode.image(for: oversized) == nil && PageQRCode.image(for: "") == nil)

        let space = store.state.currentSpace
        let selected = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "QR selected fixture",
            url: "https://qr.example.test/selected")
        var pinned = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "QR pinned fixture",
            url: ascii, location: .pinned)
        pinned.pinnedURL = "https://qr.example.test/pinned-original"
        let previousTab = store.selectedTab?.id
        store.change {
            $0.tabs.append(contentsOf: [selected, pinned])
            $0.select(selected.id)
        }
        defer {
            store.pageQR = nil
            store.change {
                $0.remove(selected.id)
                $0.remove(pinned.id)
                if let previousTab { $0.select(previousTab) }
            }
        }

        let title = BrowserCommands.definition(.pageQR).title
        if let sidebar = await sidebarMenu(
            pinned.title, containing: title, in: window, identifier: InterfaceID.sidebarTab(pinned.id)),
            sidebar.items.first?.title == BrowserCommands.definition(.copyLink).title,
            let item = sidebar.item(withTitle: title)
        {
            check(
                "Sidebar feature and toggle rows keep an icon and plain rows do not",
                item.image != nil && sidebar.items.first?.image == nil
                    && sidebar.item(withTitle: "静音标签")?.image != nil
                    && sidebar.item(withTitle: "取消固定并移到 Today")?.image != nil
                    && sidebar.item(withTitle: "添加到 Favorites")?.image == nil
                    && sidebar.item(withTitle: BrowserCommands.definition(.changeTabIcon).title)?.image != nil
                    && sidebar.item(withTitle: BrowserCommands.definition(.adjustTabVolume).title)?.image
                        != nil
                    && sidebar.item(withTitle: "移到 Space")?.image != nil
                    && sidebar.item(withTitle: "移到文件夹")?.image != nil
                    && sidebar.item(withTitle: BrowserCommands.definition(.renameTab).title)?.image == nil)
            sidebar.performActionForItem(at: sidebar.index(of: item))
            let shown = await IntegrationRunner.waitFor {
                guard let imageView = qrImageView(in: window), imageView.bounds.width > 100,
                    let image = imageView.image
                else { return false }
                let frame = window.convertToScreen(imageView.convert(imageView.bounds, to: nil))
                let atTopRight =
                    frame.midY > window.frame.midY && window.frame.maxX - frame.maxX <= 48
                    && window.frame.maxX - frame.maxX >= 8 && abs(frame.width - frame.height) < 8
                return PageQRCode.payload(in: image) == ascii && store.pageQR?.url == ascii
                    && store.selectedTab?.id == selected.id && atTopRight
            }
            check(
                "The sidebar menu shows a QR code of that tab's current URL at the top right",
                shown && store.tab(pinned.id)?.pinnedURL != ascii)
        } else {
            check("The sidebar menu shows a QR code of that tab's current URL at the top right", false)
        }
        store.pageQR = nil
        _ = await IntegrationRunner.waitFor { qrImageView(in: window) == nil }

        let pageMenu = openPageMenu(in: window)
        check(
            "The top-right menu lists the page QR code with the other page actions",
            pageMenu?.items.prefix(3).compactMap(\.browserCommand) == [.copyLink, .copyMarkdownLink, .pageQR])
        let openedTools = clickFeatured(.tools, in: window)
        let presented = await IntegrationRunner.waitFor { window.attachedSheet != nil }
        check("The Tools chip opens a fresh editor for arbitrary text",
            openedTools && presented && store.tools?.input == "" && store.tools?.mode == .qr)
        store.tools = nil
        _ = await IntegrationRunner.waitFor { window.attachedSheet == nil }
        let activated = clickFeatured(.pageQR, in: window)
        let selectedShown =
            activated
            ? await IntegrationRunner.waitFor {
                store.pageQR?.url == selected.url
                    && qrImageView(in: window)?.image.flatMap { PageQRCode.payload(in: $0) } == selected.url
            } : false
        check("The top-right menu encodes the selected tab, not another tab's pinned URL", selectedShown)
        store.pageQR = nil
        _ = await IntegrationRunner.waitFor { qrImageView(in: window) == nil }
        let oversizedTab = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "QR oversized fixture", url: oversized)
        store.change {
            $0.tabs.append(oversizedTab)
            $0.select(oversizedTab.id)
        }
        defer { store.change { $0.remove(oversizedTab.id) } }
        let oversizedMenu = openPageMenu(in: window)
        let oversizedItem = oversizedMenu?.item(withTitle: title)
        check(
            "An oversized address cannot open a QR code",
            oversizedItem?.isEnabled == false && oversizedItem?.view is FeaturedMenuRow
                && oversizedMenu?.item(withTitle: "复制链接")?.view == nil
                && oversizedMenu?.item(withTitle: BrowserCommands.definition(.websiteAutomation).title)?.view
                    is FeaturedMenuRow
                && BrowserCommands.definition(.pageQR).inPalette)
        await checkPageMenuCommands(
            store: store, window: window, today: selected, pinned: pinned, check: check)
    }

    private static func checkPageMenuCommands(
        store: BrowserStore, window: NSWindow, today: BrowserTab, pinned: BrowserTab,
        check: (String, Bool) -> Void
    ) async {
        let originalBindings = store.state.replicaKeyBindings
        store.setShortcut(command: .find, key: "g", modifiers: [.option, .command])
        defer {
            store.change { $0.replicaKeyBindings = originalBindings }
            store.onCommandsChanged?()
        }
        store.select(today.id)
        let todayMenu = openPageMenu(in: window)
        let copied = await verifyCopy(matching: "[\(today.title)](\(today.url))") {
            activate(.copyMarkdownLink, in: todayMenu)
        }
        check("The page menu copies the selected tab as a Markdown link", copied)
        let find = todayMenu?.item(withTitle: BrowserCommands.definition(.find).title)
        let found = activate(.find, in: todayMenu)
        let findVisible = await IntegrationRunner.waitFor { buttonEnabled("关闭查找", in: window) == true }
        check(
            "Find in the page menu shows the customized shortcut and opens the find bar",
            find?.keyEquivalent == "g" && find?.keyEquivalentModifierMask == [.option, .command] && found
                && findVisible)
        store.showFind = false
        let tools = todayMenu?.item(withTitle: "页面工具")?.submenu
        let session = store.cachedActiveController
        let zoomed = activate(.zoomIn, in: tools) && (session?.pageZoom ?? 0) > 1
        check(
            "Page tools zoom and reset the current page, and offer capture and print",
            zoomed && activate(.zoomReset, in: tools) && session?.pageZoom == 1
                && tools?.items.contains { $0.browserCommand == .capturePage && $0.isEnabled } == true
                && tools?.items.contains { $0.browserCommand == .printPage && $0.isEnabled } == true)

        let originalDirection = store.state.splitVertical
        store.change { $0.split(with: pinned.id) }
        let splitMenu = openPageMenu(in: window)
        check(
            "Changing the regular split direction keeps both tabs open",
            activate(.toggleSplitOrientation, in: splitMenu) && store.state.splitVertical != originalDirection
                && store.selectedTab?.id == today.id && store.secondaryTab?.id == pinned.id)
        store.select(pinned.id)
        let staleClose = activate(.closeTab, in: splitMenu)
        check(
            "Changing the focused split pane invalidates an open menu's close action",
            staleClose && store.tab(today.id) != nil && store.tab(pinned.id)?.suspended == false)
        store.change {
            $0.splitVertical = originalDirection
            $0.secondaryTabID = nil
        }
        let pinnedMenu = openPageMenu(in: window)
        let unpinItem = pinnedMenu?.item(withTitle: "取消固定并移到 Today")
        let offersUnpin =
            unpinItem != nil && unpinItem?.view is FeaturedMenuRow
            && pinnedMenu?.item(withTitle: "固定标签") == nil
            && pinnedMenu?.item(withTitle: "添加到 Favorites")?.view == nil
        let soundIcon = pinnedMenu?.item(withTitle: "静音标签")?.image?.tiffRepresentation
        let muted = activate(.muteTab, in: pinnedMenu)
        let mutedMenu = openPageMenu(in: window)
        let mutedIcon = mutedMenu?.item(withTitle: "取消静音标签")?.image?.tiffRepresentation
        check(
            "The page menu reflects the pin and mute state of the selected tab",
            offersUnpin && muted && store.tab(pinned.id)?.isMuted == true
                && store.tab(today.id)?.isMuted == false
                && soundIcon != nil && mutedIcon != nil && soundIcon != mutedIcon)
        let favorited = activate(.favoriteTab, in: mutedMenu)
        let favoriteMenu = openPageMenu(in: window)
        let backToToday = favoriteMenu?.item(withTitle: "取消收藏并移到 Today")
        check(
            "A favorite offers a move back to Today and cannot be added twice",
            favorited && backToToday != nil && backToToday?.view is FeaturedMenuRow
                && favoriteMenu?.item(withTitle: "添加到 Favorites") == nil
                && clickFeatured(.todayTab, in: window) && store.tab(pinned.id)?.location == .today)

        let closed = activate(.closeTab, in: openPageMenu(in: window))
        let empty = openPageMenu(in: window)
        let globalCommands = empty?.items.compactMap(\.browserCommand)
        let archived = store.state.archive.first?.tab.id == pinned.id && store.selectedTab == nil
        let restored = activate(.restore, in: empty)
        check(
            "The empty page menu can restore the just-archived tab and keeps browser destinations available",
            closed && archived && globalCommands == [.tools, .newTab, .restore, .history, .downloads, .settings]
                && restored && store.selectedTab?.url == pinned.url)
        if restored, let tab = store.selectedTab, tab.url == pinned.url { store.change { $0.remove(tab.id) } }
    }

    /// True when `view` is the web document or sits inside it. Asking that subtree for a
    /// menu calls into the web process, which never returns while the page is suspended.
    private static func insideWebView(_ view: NSView) -> Bool {
        var current: NSView? = view
        while let candidate = current {
            if candidate is WKWebView { return true }
            current = candidate.superview
        }
        return false
    }

    private static func sidebarMenu(
        _ title: String, containing itemTitle: String, in window: NSWindow, identifier: String? = nil
    ) async -> NSMenu? {
        var matchingMenu: NSMenu?
        _ = await IntegrationRunner.waitFor {
            let start: NSView?
            let point: NSPoint
            if let identifier, let row = view(identifier: identifier, in: window) {
                let frame = row.convert(row.bounds, to: nil)
                start = row
                point = NSPoint(x: frame.midX, y: frame.midY)
            } else if let hitPoint = hittableButtonPoint(title, in: window), let content = window.contentView,
                let hit = content.hitTest(content.superview?.convert(hitPoint, from: nil) ?? hitPoint)
            {
                start = hit
                point = hitPoint
            } else {
                return false
            }
            guard let start, let event = IntegrationRunner.mouseEvent(.rightMouseDown, at: point, in: window)
            else { return false }
            var current: NSView? = start
            while let candidate = current {
                if insideWebView(candidate) { break }
                if let menu = candidate.menu(for: event), menu.item(withTitle: itemTitle) != nil {
                    matchingMenu = menu
                    return true
                }
                current = candidate.superview
            }
            return false
        }
        return matchingMenu
    }

    /// The sidebar's own keys: ↑↓ walk the rows, ←→ fold folders, Return opens, Space previews,
    /// ⌫ closes, and Esc or a typed letter drops the ring. Keys go through the app's event queue,
    /// as they do for a person, so the sidebar's monitor sees them.
    private static func checkSidebarKeys(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let space = store.state.currentSpaceID
        let profile = store.state.currentSpace.profileID
        let folder = TabFolder(spaceID: space, title: "Keys folder")
        var nested = TabFolder(spaceID: space, title: "Keys nested")
        nested.parentID = folder.id
        nested.collapsed = true
        func tab(_ name: String, pinned: Bool, in parent: UUID? = nil) -> BrowserTab {
            BrowserTab(
                spaceID: space, profileID: profile, title: "Keys \(name)", url: "about:blank",
                location: pinned ? .pinned : .today, folderID: parent)
        }
        let inner = tab("inner", pinned: true, in: folder.id)
        let second = tab("second", pinned: true, in: folder.id)
        let today = tab("today", pinned: false)
        store.change { state in
            state.folders.append(contentsOf: [folder, nested])
            state.tabs.append(contentsOf: [inner, second, today])
            state.select(today.id)
            if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                state.spaces[i].pinnedSectionCollapsed = false
            }
        }
        defer {
            store.releaseSidebarTyping()
            store.change { state in
                for id in [inner.id, second.id, today.id] { state.remove(id) }
                state.archive.removeAll { [inner.id, second.id, today.id].contains($0.tab.id) }
                state.folders.removeAll { $0.id == folder.id || $0.parentID == folder.id }
            }
        }
        func post(_ code: Int, _ character: String = " ") async {
            // A page that holds the keyboard keeps the keys. The sidebar has them once nothing does.
            window.makeFirstResponder(nil)
            if let event = NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: character, charactersIgnoringModifiers: character,
                isARepeat: false, keyCode: UInt16(code))
            {
                NSApp.postEvent(event, atStart: false)
            }
            try? await Task.sleep(for: .milliseconds(80))
        }
        func collapsed(_ id: UUID) -> Bool? { store.state.folders.first { $0.id == id }?.collapsed }

        // A freshly selected page takes the keyboard once its mount ends. Let that finish, then
        // hand the keyboard to the sidebar, as it is after a click there with no page focused.
        _ = await IntegrationRunner.waitFor { control(today.title, role: .button, in: window) != nil }
        try? await Task.sleep(for: .milliseconds(300))
        window.makeFirstResponder(nil)
        store.sidebarKeyboard = true
        store.sidebarFocus.row = nil
        await post(125)
        let startsOnSelected = store.sidebarFocus.row == today.id
        await post(126)
        check(
            "Down rests the ring on the selected tab and Up moves it to the row above",
            startsOnSelected && store.sidebarFocus.row == second.id)
        await post(123)
        check(
            "Left on a tab inside a folder moves the ring to that folder",
            store.sidebarFocus.row == folder.id)
        await post(123)
        let folded = collapsed(folder.id) == true && store.sidebarFocus.row == folder.id
        await post(124)
        let unfolded = collapsed(folder.id) == false && store.sidebarFocus.row == folder.id
        check("Left folds a rested folder and Right unfolds it", folded && unfolded)
        await post(124)
        check("Right on an open folder moves the ring to its first row", store.sidebarFocus.row == nested.id)
        await post(125)
        await post(36)
        check(
            "Return opens the rested tab",
            store.sidebarFocus.row == inner.id && store.selectedTab?.id == inner.id)
        await post(125)
        await post(49)
        let previewed = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.sidebarPreviewTabID == second.id
        }
        await post(49)
        check(
            "Space previews the rested tab without switching to it and Space again hides it",
            previewed && store.sidebarPreviewTabID == nil && store.selectedTab?.id == inner.id)
        await post(51)
        check(
            "Delete suspends a rested pinned tab and keeps it in the sidebar",
            store.tab(second.id)?.suspended == true)
        await post(125)
        await post(51)
        let archived = await IntegrationRunner.waitFor { store.tab(today.id) == nil }
        check("Delete archives a rested Today tab", archived)
        await post(126)
        await post(53)
        let dropped = store.sidebarFocus.row == nil
        await post(125)
        await post(0, "k")
        check(
            "Esc drops the ring, and a typed letter drops it and starts Type Travel instead",
            dropped && store.typeTravelQuery == "k" && store.sidebarFocus.row == nil)
    }

    /// The fill of a list row at the point the URL-style check reads: inside the padding, under the label.
    private static func rowFill(_ tab: BrowserTab, in window: NSWindow, leadingOffset: CGFloat? = nil)
        -> (r: Double, g: Double, b: Double)?
    {
        guard let frame = control(tab.title, role: .button, in: window)?.accessibilityFrame?() else {
            return nil
        }
        let x = leadingOffset.map { frame.minX + $0 } ?? frame.midX
        guard let band = strip(ofRow: frame, from: x, width: 1, in: window) else { return nil }
        return pixel(band, column: band.pixelsWide / 2)
    }

    /// A strip one point tall through the middle of the row, starting `from` on screen. One read
    /// per row: the page is rendered to serve each one, so they are not cheap.
    private static func strip(ofRow frame: NSRect, from start: CGFloat, width: CGFloat, in window: NSWindow)
        -> NSBitmapImageRep?
    {
        guard let view = window.contentView else { return nil }
        let origin = view.convert(
            window.convertPoint(fromScreen: NSPoint(x: start, y: frame.midY)), from: nil)
        let rect = CGRect(x: origin.x, y: origin.y - 0.5, width: width, height: 1)
        guard let image = view.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        view.cacheDisplay(in: rect, to: image)
        return image
    }

    private static func pixel(_ image: NSBitmapImageRep, column: Int) -> (r: Double, g: Double, b: Double)? {
        guard column >= 0, column < image.pixelsWide,
            let color = image.colorAt(x: column, y: image.pixelsHigh / 2)
        else { return nil }
        return (Double(color.redComponent), Double(color.greenComponent), Double(color.blueComponent))
    }

    private static func isRed(_ pixel: (r: Double, g: Double, b: Double)?) -> Bool {
        guard let pixel else { return false }
        return pixel.r > 0.7 && pixel.g < 0.35 && pixel.b < 0.35
    }

    private static func hasRed(in image: NSBitmapImageRep?) -> Bool {
        guard let image else { return false }
        return (0..<image.pixelsWide).contains { isRed(pixel(image, column: $0)) }
    }

    /// Where a row's red icon begins, as an x position on screen: the first red column from the
    /// row's left edge.
    private static func redIconStart(ofRow title: String, in window: NSWindow) -> CGFloat? {
        guard
            let frame = control(title, role: .button, in: window)?.accessibilityFrame?(),
            let band = strip(ofRow: frame, from: frame.minX, width: 90, in: window)
        else { return nil }
        guard let column = (0..<band.pixelsWide).first(where: { isRed(pixel(band, column: $0)) }) else {
            return nil
        }
        return frame.minX + CGFloat(column) * 90 / CGFloat(band.pixelsWide)
    }

    private static func hasRedIcon(atRowEnd title: String, in window: NSWindow) -> Bool {
        guard let frame = control(title, role: .button, in: window)?.accessibilityFrame?() else {
            return false
        }
        // The summary sits at the row's end, before the count.
        let band = strip(ofRow: frame, from: frame.maxX - 70, width: 60, in: window)
        return hasRed(in: band)
    }

    /// The sidebar layout rules: a folder chevron starts at its row's edge, children are indented
    /// inside it, a closed folder reads its count as its value and shows the pages it holds, and a
    /// Tag never covers a URL color.
    private static func checkSidebarHierarchy(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let space = store.state.currentSpaceID
        let profile = store.state.currentSpace.profileID
        // Half red, half clear: the first red column of a row is where its icon starts.
        let file = store.repository.file.deletingLastPathComponent().appendingPathComponent(
            "icon-hierarchy.tiff")
        let fixture = HStack(spacing: 0) {
            Color.red
            Color.clear
        }.frame(width: 320, height: 160)
        guard let data = ImageRenderer(content: fixture).nsImage?.tiffRepresentation else {
            throw StateError.invalid("Could not create image icon fixture")
        }
        try data.write(to: file)
        let icon = try await IconImage.importing(file)
        try FileManager.default.removeItem(at: file)

        let outer = TabFolder(spaceID: space, title: "Hierarchy outer")
        var inner = TabFolder(spaceID: space, title: "Hierarchy inner")
        inner.parentID = outer.id
        func tab(_ name: String, in folder: UUID?) -> BrowserTab {
            BrowserTab(
                spaceID: space, profileID: profile, title: "Hierarchy \(name)", url: "about:blank",
                location: .pinned, folderID: folder)
        }
        let sibling = tab("sibling", in: outer.id)
        let nested = tab("nested", in: inner.id)
        var styled = tab("styled", in: nil)
        styled.url = "https://hierarchy.example.test/styled"
        styled.tagged = true
        let prefix = "https://hierarchy.example.test/"
        defer {
            store.change { state in
                state.tabStyleRules?.removeAll { $0.urlPrefix.hasPrefix(prefix) }
                for id in [sibling.id, nested.id, styled.id] { state.remove(id) }
                state.folders.removeAll { $0.id == outer.id || $0.parentID == outer.id }
            }
        }
        store.change { state in
            state.folders.append(contentsOf: [outer, inner])
            state.tabs.append(contentsOf: [sibling, nested, styled])
            for id in [outer.id, inner.id] { state.setIcon(icon, for: .folder(id)) }
            for tab in [sibling, nested] { state.setIcon(icon, for: .tab(tab.id)) }
            state.tabStyleRules =
                (state.tabStyleRules ?? []) + [
                    TabStyleRule(urlPrefix: prefix, backgroundHex: "C3EBDD", iconPrefix: nil)!
                ]
            if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                state.spaces[i].pinnedSectionCollapsed = false
            }
        }
        store.revealFolder(inner.id)
        let titles = [outer.title, inner.title, sibling.title, nested.title, styled.title]
        let shown = await IntegrationRunner.waitFor { titles.allSatisfy { hittable($0, in: window) } }
        check("Hierarchy fixture shows both folder levels and the styled row", shown)

        // The red icon of a flush folder starts after exactly the chevron and its gap. Children
        // then keep their ordinary row inset, so each one sits visibly inside its folder.
        func iconInset(_ icon: CGFloat?, row title: String) -> CGFloat? {
            guard let icon, let frame = control(title, role: .button, in: window)?.accessibilityFrame?()
            else { return nil }
            return icon - frame.minX
        }
        let folderIcon = redIconStart(ofRow: outer.title, in: window)
        let childIcon = redIconStart(ofRow: sibling.title, in: window)
        let nestedFolderIcon = redIconStart(ofRow: inner.title, in: window)
        let nestedTabIcon = redIconStart(ofRow: nested.title, in: window)
        let outerInset = iconInset(folderIcon, row: outer.title)
        let innerInset = iconInset(nestedFolderIcon, row: inner.title)
        check(
            "A folder's chevron starts flush with its row",
            [outerInset, innerInset].allSatisfy { $0 != nil }
                && abs((outerInset ?? 0) - 18) <= 1 && abs((innerInset ?? 0) - 18) <= 1)
        check(
            "A child sits one row inset inside its folder, at every level",
            [folderIcon, childIcon, nestedFolderIcon, nestedTabIcon].allSatisfy { $0 != nil }
                && abs((childIcon ?? 0) - (folderIcon ?? 0) - 12) <= 1
                && abs((nestedFolderIcon ?? 0) - (folderIcon ?? 0) - 18) <= 1
                && abs((nestedTabIcon ?? 0) - (nestedFolderIcon ?? 0) - 12) <= 1)

        // A Tag on a row without a URL color tints the fill; with one, the rule color is untouched.
        let plain = rowFill(sibling, in: window)
        store.change { state in
            if let i = state.tabs.firstIndex(where: { $0.id == sibling.id }) { state.tabs[i].tagged = true }
        }
        _ = await IntegrationRunner.waitFor {
            sidebarTagMarkVisible(sibling, in: window)
        }
        let washed = rowFill(sibling, in: window)
        let tinted =
            (plain != nil && washed != nil)
            && abs((plain?.r ?? 0) - (washed?.r ?? 0)) + abs((plain?.g ?? 0) - (washed?.g ?? 0))
                + abs((plain?.b ?? 0) - (washed?.b ?? 0)) > 0.02
        check("A Tag tints the fill of a row that has no URL color", tinted)
        check(
            "A Tag leaves the URL color of a styled row untouched",
            sidebarAppearance(styled, in: window, matching: "C3EBDD")?.matchesColor == true)

        store.change { $0.setFolderCollapsed([outer.id], true) }
        let value = await IntegrationRunner.waitFor {
            let readValue: (() -> Any?)? = control(outer.title, role: .button, in: window)?.accessibilityValue
            return (readValue?() as? String) == "2 项"
        }
        let named = control(outer.title, role: .button, in: window)?.accessibilityLabel?() == outer.title
        check(
            "A closed folder reads its count as its value, not as part of its name",
            value && named && hasRedIcon(atRowEnd: outer.title, in: window))
    }

    /// The「复用原版 Arc 的浏览器 Cookie」switch, on a session that really inherited Arc.
    /// `listed`: the 离线数据 section shows it on by default and it flips both ways.
    /// `buttonDropsCookie`: while it is off, the import button stops naming Cookie. `titles`
    /// are the button's accessibility titles while the switch is on and off, for the report.
    static func arcCookieSwitchCheck(
        store: BrowserStore, sheet: NSWindow
    ) async -> (listed: Bool, buttonDropsCookie: Bool, titles: [String]) {
        func arrived(_ identifier: String) async -> Bool {
            await IntegrationRunner.waitFor {
                identified(identifier, in: sheet)?.isAccessibilityEnabled?() == true
            }
        }
        func importTitle() -> String? {
            let button = identified(InterfaceID.settingsOfflineImport, in: sheet)
            return button?.accessibilityTitle?() ?? button?.accessibilityLabel?()
        }
        control("", role: .button, in: sheet, identifier: InterfaceID.settingsCategory(.sync))?
            .accessibilityPerformPress?()
        let toggle = InterfaceID.settingsReuseArcCookies
        let shown = await arrived(toggle)
        let startsOn = store.state.arcCookiesReused
        // The 离线数据 section ends the chapter, so its lower rows only exist once scrolled in.
        if let scroll = (identified(toggle, in: sheet) as? NSView)?.enclosingScrollView {
            scrollToFraction(scroll, 1)
        }
        let importShown = await arrived(InterfaceID.settingsOfflineImport)
        let titleWhileOn = importTitle()
        _ = identified(toggle, in: sheet)?.accessibilityPerformPress?()
        let off = await IntegrationRunner.waitFor { !store.state.arcCookiesReused }
        // The title follows the state on the next render, so it is awaited, not read.
        let titleDropped = await IntegrationRunner.waitFor { importTitle()?.contains("Cookie") != true }
        let titleWhileOff = importTitle()
        _ = identified(toggle, in: sheet)?.accessibilityPerformPress?()
        let on = await IntegrationRunner.waitFor { store.state.arcCookiesReused }
        return (
            shown && startsOn && off && on, importShown && off && titleDropped,
            [titleWhileOn, titleWhileOff].compactMap { $0 }
        )
    }

    /// The「标记与文件夹」switches, the scope hints, and the「撤销」bar after a settings change.
    private static func checkSettingsFeedback(
        store: BrowserStore, sheet: NSWindow, check: (String, Bool) -> Void
    ) async {
        func chapter(_ category: SettingsCategory) -> AnyObject? {
            control("", role: .button, in: sheet, identifier: InterfaceID.settingsCategory(category))
        }
        // The「标记与文件夹」switches and the routing host field are found by identifier: in a
        // grouped Form a toggle and a titled field do not report their text the way a button does.
        func flip(_ identifier: String) {
            _ = identified(identifier, in: sheet)?.accessibilityPerformPress?()
        }
        func arrived(_ identifier: String) async -> Bool {
            await IntegrationRunner.waitFor {
                identified(identifier, in: sheet)?.isAccessibilityEnabled?() == true
            }
        }
        let rulesBefore = store.state.routingRules
        let bindingsBefore = store.state.replicaKeyBindings
        let documentBefore = store.state.importedKeyBindingsDocument
        var marked: UUID?
        var probe: UUID?
        defer {
            store.dismissSettingsUndo()
            store.change { state in
                state.loadsTaggedOnLaunch = nil
                state.selectsTaggedOnHover = nil
                state.newFoldersStartCollapsed = nil
                state.defaultFolderIcon = nil
                if let marked { state.tabs.removeAll { $0.id == marked } }
                if let probe { state.folders.removeAll { $0.id == probe } }
                state.routingRules = rulesBefore
                state.restoreShortcutOverrides(bindings: bindingsBefore, importedDocument: documentBefore)
            }
            store.onCommandsChanged?()
        }

        _ = chapter(.tabs)?.accessibilityPerformPress?()
        let loads = InterfaceID.settingsTaggedLaunchLoad
        let shown = await arrived(loads)
        var markedTab = BrowserTab(
            spaceID: store.state.currentSpaceID, profileID: store.state.currentSpace.profileID,
            title: "Launch load probe", url: "https://launch.example.test/", location: .pinned)
        markedTab.tagged = true
        marked = markedTab.id
        let startsOn = store.state.taggedPagesLoadOnLaunch
        store.change { $0.tabs.append(markedTab) }
        flip(loads)
        let off = await IntegrationRunner.waitFor {
            store.state.loadsTaggedOnLaunch == false && store.state.taggedPagesToLoad().isEmpty
        }
        flip(loads)
        let on = await IntegrationRunner.waitFor {
            store.state.taggedPagesLoadOnLaunch
                && store.state.taggedPagesToLoad().contains { $0.id == marked }
        }
        check(
            "Settings can switch the launch load of marked pages off and on again",
            shown && startsOn && off && on)

        let hoverSwitch = InterfaceID.settingsTaggedHoverSwitch
        let hoverShown = await arrived(hoverSwitch)
        let hoverStartsOn = store.state.taggedTabsSwitchOnHover
        flip(hoverSwitch)
        let hoverOff = await IntegrationRunner.waitFor { store.state.selectsTaggedOnHover == false }
        store.scheduleTaggedHoverSelect(markedTab.id, hovering: true, tagged: true)
        try? await Task.sleep(nanoseconds: 450_000_000)
        let stayed = store.selectedTab?.id != markedTab.id
        store.scheduleTaggedHoverSelect(markedTab.id, hovering: false, tagged: true)
        flip(hoverSwitch)
        let hoverOn = await IntegrationRunner.waitFor { store.state.taggedTabsSwitchOnHover }
        check(
            "Settings can switch the hover select of marked tabs off and on again",
            hoverShown && hoverStartsOn && hoverOff && stayed && hoverOn)

        let collapses = InterfaceID.settingsNewFolderCollapsed
        let collapseShown = await arrived(collapses)
        flip(collapses)
        var made: UUID?
        store.change { made = $0.addFolder(titled: "Defaults probe", parentID: nil) }
        probe = made
        flip(collapses)
        let openAgain = await IntegrationRunner.waitFor { store.state.newFolderStartsCollapsed == false }
        check(
            "A folder made with「新建的文件夹默认折叠」on starts closed",
            collapseShown && made != nil
                && store.state.folders.first { $0.id == made }?.collapsed == true && openAgain)
        check(
            "Settings offers the default icon for new folders",
            buttonEnabled("新建文件夹的默认图标…", in: sheet) == true)

        let spaces = store.state.spaces.filter { $0.profileID == store.state.currentSpace.profileID }
            .map(\.title)
        func hint(_ category: SettingsCategory) -> String {
            // SwiftUI's `accessibilityHint` is read back as the element's help.
            let read: (() -> Any?)? =
                identified(InterfaceID.settingsHeading(category), in: sheet)?.accessibilityHelp
            return read?() as? String ?? ""
        }
        let profileHint = hint(.privacy)
        let tabsHint = hint(.tabs)
        check(
            "Resting on a chapter heading says where its settings reach, and which Spaces use the Profile",
            tabsHint == "对所有 Space 生效" && profileHint.contains("它用于：")
                && spaces.allSatisfy { profileHint.contains($0) })
        _ = chapter(.tabs)?.accessibilityPerformPress?()
        let chip = await IntegrationRunner.waitFor {
            control("作用范围：当前 Space", role: .staticText, in: sheet) != nil
        }
        check("The live-folder rule carries the narrower scope it really has", chip)

        let colorBefore = store.state.currentSpace.color
        let target = colorBefore.caseInsensitiveCompare("CADFD8") == .orderedSame ? "DBD4EF" : "CADFD8"
        store.setSpaceBackground(target)
        let offered = await IntegrationRunner.waitFor { buttonEnabled("撤销设置修改", in: sheet) == true }
        _ = await press("撤销设置修改", in: sheet)
        let colorBack = await IntegrationRunner.waitFor {
            store.state.currentSpace.color.caseInsensitiveCompare(colorBefore) == .orderedSame
        }
        check(
            "Changing the Space color offers undo, which puts the color back and clears the bar",
            offered && colorBack && store.settingsUndo == nil)

        store.setShortcut(command: .toggleSidebar, key: "b", modifiers: [.command, .option])
        let shortcutOffered = await IntegrationRunner.waitFor {
            store.settingsUndo?.message == "已修改快捷键" && buttonEnabled("撤销设置修改", in: sheet) == true
        }
        _ = await press("撤销设置修改", in: sheet)
        check(
            "Changing a shortcut offers undo, which restores the key bindings",
            shortcutOffered && store.state.replicaKeyBindings == bindingsBefore
                && store.state.importedKeyBindingsDocument == documentBefore)

        _ = chapter(.routing)?.accessibilityPerformPress?()
        let littleSettings = await arrived(InterfaceID.littleArcExternal)
        check("Little Arc switches and the archive picker share the routing chapter",
              littleSettings && [InterfaceID.littleArcGlobal, InterfaceID.littleArcClick, InterfaceID.littleArcArchive]
                .allSatisfy { identified($0, in: sheet) != nil })
        let ruleField = await IntegrationRunner.waitFor {
            identified(InterfaceID.routingRuleHost, in: sheet)?.isAccessibilityEnabled?() == true
        }
        var typed = false
        if ruleField, let field = identified(InterfaceID.routingRuleHost, in: sheet) {
            typed = await enterText("undo.example", field: field, in: sheet)
        }
        let addedRoute = await press("路由到当前 Space", in: sheet)
        let added = store.state.routingRules.contains { $0.hostSuffix == "undo.example" }
        _ = await press("撤销设置修改", in: sheet)
        let takenBack = await IntegrationRunner.waitFor { store.state.routingRules == rulesBefore }
        check(
            "Adding a routing rule offers undo, which takes the rule back",
            ruleField && typed && addedRoute && added && takenBack)
    }

    /// 「已标记 N」 beside the headings leaves only the tagged rows, and brings the rest back.
    private static func checkTagFilter(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let space = store.state.currentSpaceID
        let profile = store.state.currentSpace.profileID
        var tagged = BrowserTab(
            spaceID: space, profileID: profile, title: "Tag filter tagged", url: "about:blank",
            location: .pinned)
        tagged.tagged = true
        let plain = BrowserTab(
            spaceID: space, profileID: profile, title: "Tag filter plain", url: "about:blank",
            location: .pinned)
        store.change { state in
            state.tabs.append(contentsOf: [tagged, plain])
            if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                state.spaces[i].pinnedSectionCollapsed = false
            }
        }
        defer {
            store.sidebarTagFilter = false
            store.change { state in
                state.tabs.removeAll { $0.id == tagged.id || $0.id == plain.id }
            }
        }
        store.revealSearchSelection(plain.id)
        let shown = await IntegrationRunner.waitFor {
            hittable(tagged.title, in: window) && hittable(plain.title, in: window)
        }
        let count = store.visibleTabs.filter { $0.location == .pinned && $0.isTagged }.count
        let chip = "已标记 \(count)"
        // The heading re-renders with its count, so the switch shows a moment after the rows do.
        let offered = await IntegrationRunner.waitFor {
            control(chip, role: .button, in: window, identifier: InterfaceID.sidebarTagFilter) != nil
        }
        guard offered else {
            check("The headings offer a「已标记 N」switch that counts the tagged pinned tabs", false)
            return
        }
        _ = await press(chip, identifier: InterfaceID.sidebarTagFilter, in: window)
        let filtered = await IntegrationRunner.waitFor {
            store.sidebarTagFilter && !hittable(plain.title, in: window) && hittable(tagged.title, in: window)
        }
        let rows = SidebarListRow.rows(in: store)
        let listsTagged = rows.contains {
            if case .entry(let entry, _) = $0 { return entry.id == tagged.id } else { return false }
        }
        let listsPlain = rows.contains {
            if case .entry(let entry, _) = $0 { return entry.id == plain.id } else { return false }
        }
        check(
            "The headings offer a「已标记 N」switch that counts the tagged pinned tabs", shown && count > 0)
        check(
            "「已标记」 leaves only the tagged rows on screen",
            filtered && listsTagged && !listsPlain)
        _ = await press(chip, identifier: InterfaceID.sidebarTagFilter, in: window)
        let restored = await IntegrationRunner.waitFor {
            !store.sidebarTagFilter && hittable(plain.title, in: window)
        }
        check("「已标记」again brings the other rows back", restored)
    }

    private static func textFields(in view: NSView?) -> [NSTextField] {
        guard let view else { return [] }
        if let field = view as? NSTextField { return [field] }
        return view.subviews.flatMap { textFields(in: $0) }
    }

    /// Presses `button` in the next app-modal alert, which `prompt` and the folder delete prompt both
    /// are. An editable field gets `text` first, and `read` sees every line of the alert. Waiting until
    /// the action returns would deadlock on the modal run loop, so this has to be armed beforehand.
    private static func answerNextAlert(
        _ button: String, typing text: String? = nil, read: @escaping (String) -> Void = { _ in }
    ) -> Timer {
        let timer = Timer(timeInterval: 0.05, repeats: true) { timer in
            MainActor.assumeIsolated {
                guard let modal = NSApp.modalWindow else { return }
                // The alert installs its accessory field in the content view once it is on screen.
                let fields = textFields(in: modal.contentView)
                guard !fields.isEmpty,
                    let press = control(button, role: .button, in: modal)?.accessibilityPerformPress
                else { return }
                timer.invalidate()
                if let text, let field = fields.first(where: { $0.isEditable }) { field.stringValue = text }
                read(fields.map(\.stringValue).joined(separator: "\n"))
                _ = press()
            }
        }
        for mode in [RunLoop.Mode.common, .modalPanel, .eventTracking] {
            RunLoop.main.add(timer, forMode: mode)
        }
        return timer
    }

    /// The folder row's menu and clicks: rename, sub-folder, whole-tree folds, new tab, split and the
    /// delete prompt. Runs on its own nested folders and leaves none of them behind.
    private static func checkFolderMenu(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let space = store.state.currentSpaceID
        let profile = store.state.currentSpace.profileID
        let parent = TabFolder(spaceID: space, title: "Folder menu fixture")
        var nested = TabFolder(spaceID: space, title: "Folder menu nested")
        nested.parentID = parent.id
        func tab(_ name: String, in folder: UUID) -> BrowserTab {
            var tab = BrowserTab(
                spaceID: space, profileID: profile, title: "Folder menu \(name)", url: "about:blank",
                location: .pinned)
            tab.folderID = folder
            return tab
        }
        let first = tab("first", in: parent.id)
        let second = tab("second", in: parent.id)
        let third = tab("third", in: nested.id)
        store.change { state in
            state.folders.append(contentsOf: [parent, nested])
            state.tabs.append(contentsOf: [first, second, third])
            if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                state.spaces[i].pinnedSectionCollapsed = false
            }
        }
        store.revealFolder(parent.id)
        // The row has to be on screen and hit-testable before anything is clicked or right-clicked.
        let settled = await IntegrationRunner.waitFor { hittable(parent.title, in: window) }
        check("Folder menu fixture shows its folder row", settled)
        func folder(_ id: UUID) -> TabFolder? { store.state.folders.first { $0.id == id } }
        func perform(_ item: String, on title: String) async {
            guard let menu = await sidebarMenu(title, containing: item, in: window),
                let entry = menu.item(withTitle: item)
            else { return }
            menu.performActionForItem(at: menu.index(of: entry))
        }
        var opened: [UUID] = []
        // A confirmed delete lifts the sub-folder to the top level, so track it by id, not by parent.
        var folderIDs: Set<UUID> = [parent.id, nested.id]
        defer {
            store.palette = nil
            store.change { state in
                for id in opened + [first.id, second.id, third.id] { state.remove(id) }
                state.folders.removeAll { folderIDs.contains($0.id) }
            }
        }

        let menuItems = [
            BrowserCommands.definition(.changeTabIcon).title, "重命名…", "新建子文件夹…", "在文件夹里新建标签页",
            "在分屏中打开全部标签页", "展开全部", "折叠全部", "删除文件夹，保留内容…",
        ]
        if let menu = await sidebarMenu(parent.title, containing: "重命名…", in: window) {
            let titles = menu.items.map(\.title)
            check(
                "Folder menu offers rename, sub-folder, new tab, split and whole-tree folds",
                menuItems.allSatisfy(titles.contains) && !titles.contains("删除文件夹，保留内容"))
        } else {
            check(
                "Folder menu offers rename, sub-folder, new tab, split and whole-tree folds", false)
        }

        await perform("折叠全部", on: parent.title)
        let folded = await IntegrationRunner.waitFor {
            folder(parent.id)?.collapsed == true && folder(nested.id)?.collapsed == true
        }
        check(
            "Fold all closes the folder and the folders below it",
            folded && !store.sidebarEntries().contains { $0.id == nested.id })
        await perform("展开全部", on: parent.title)
        let expanded = await IntegrationRunner.waitFor {
            folder(parent.id)?.collapsed == false && folder(nested.id)?.collapsed == false
        }
        check(
            "Expand all opens the folder and the folders below it",
            expanded && store.sidebarEntries(parentID: parent.id).contains { $0.id == nested.id })

        // The tree is open now. ⌥-click closes all of it and opens it again; a plain click folds one folder.
        var optionClosed = false
        var optionOpened = false
        var plainFolded = false
        var doubleNamed = false
        var doubleKeptTree = false
        if let point = hittableButtonPoint(parent.title, in: window) {
            try? IntegrationRunner.postClick(at: point, in: window, modifiers: .option)
            optionClosed = await IntegrationRunner.waitFor {
                folder(parent.id)?.collapsed == true && folder(nested.id)?.collapsed == true
            }
            try? IntegrationRunner.postClick(at: point, in: window, modifiers: .option)
            optionOpened = await IntegrationRunner.waitFor {
                folder(parent.id)?.collapsed == false && folder(nested.id)?.collapsed == false
            }
            try? IntegrationRunner.postClick(at: point, in: window)
            plainFolded = await IntegrationRunner.waitFor {
                folder(parent.id)?.collapsed == true && folder(nested.id)?.collapsed == false
            }
            try? IntegrationRunner.postClick(at: point, in: window)
            _ = await IntegrationRunner.waitFor { folder(parent.id)?.collapsed == false }
            // The first click folds; the second names the folder and takes that fold back.
            for clicks in [1, 2] {
                guard
                    let down = IntegrationRunner.mouseEvent(
                        .leftMouseDown, at: point, in: window, clickCount: clicks),
                    let up = IntegrationRunner.mouseEvent(
                        .leftMouseUp, at: point, in: window, clickCount: clicks)
                else { break }
                NSApp.postEvent(down, atStart: false)
                NSApp.postEvent(up, atStart: false)
            }
            let timer = answerNextAlert("确定", typing: "Folder menu renamed")
            doubleNamed = await IntegrationRunner.waitFor {
                folder(parent.id)?.title == "Folder menu renamed"
            }
            timer.invalidate()
            doubleKeptTree = folder(parent.id)?.collapsed == false && folder(nested.id)?.collapsed == false
        }
        check("Option-click closes a folder together with every folder below it", optionClosed)
        check("Option-click opens a closed tree", optionOpened)
        check("Plain click folds only the folder itself", plainFolded)
        check(
            "Double-clicking a folder opens rename and leaves its tree as it was",
            doubleNamed && doubleKeptTree)
        let parentTitle = folder(parent.id)?.title ?? parent.title

        let subfolderTitle = "Folder menu subfolder"
        let subTimer = answerNextAlert("确定", typing: subfolderTitle)
        await perform("新建子文件夹…", on: parentTitle)
        let created = await IntegrationRunner.waitFor {
            store.state.folders.contains { $0.title == subfolderTitle }
        }
        subTimer.invalidate()
        let subfolder = store.state.folders.first { $0.title == subfolderTitle }
        if let subfolder { folderIDs.insert(subfolder.id) }
        check(
            "New sub-folder is filed under the folder it was made from and the sidebar moves to it",
            created && subfolder?.parentID == parent.id && subfolder?.spaceID == space
                && store.sidebarReveal?.row == subfolder?.id)

        await perform("在文件夹里新建标签页", on: parentTitle)
        let paletteOpen = store.palette == .newTab
        if let id = store.open("https://folder-menu.example.test/new") { opened.append(id) }
        let filed = await IntegrationRunner.waitFor {
            opened.first.map { id in
                store.tab(id)?.folderID == parent.id && store.tab(id)?.location == .pinned
                    && store.palette == nil && store.selectedTab?.id == id
            } == true
        }
        check("A new tab from the folder menu lands in that folder as a pinned tab", paletteOpen && filed)
        await perform("在文件夹里新建标签页", on: parentTitle)
        store.palette = nil
        var notFiled = false
        if let id = store.open("https://folder-menu.example.test/after-cancel") {
            opened.append(id)
            notFiled = store.tab(id)?.folderID == nil
        }
        check(
            "Closing that palette without opening anything drops the folder for the next new tab", notFiled)

        let members = store.state.tabs.filter { $0.folderID == parent.id }.map(\.id)
        await perform("在分屏中打开全部标签页", on: parentTitle)
        let group = store.state.splitGroups?.first { $0.parentID == parent.id }
        check(
            "Open all in split groups the folder's tabs and shows the group in the folder",
            members.count == 3 && group?.tabIDs == members && group?.location == .pinned
                && store.state.activeSplitGroupID == group?.id
                && store.sidebarEntries(parentID: parent.id).contains { $0.id == group?.id })
        if let group { store.change { $0.dissolveGroup(group.id) } }

        // A top-level folder lifts its contents to the top of the sidebar; cancel keeps it.
        var topText = ""
        let cancelTimer = answerNextAlert("取消", read: { topText = $0 })
        await perform("删除文件夹，保留内容…", on: parentTitle)
        cancelTimer.invalidate()
        let kept = folder(parent.id) != nil
        // A nested folder lifts its contents one level up.
        var nestedText = ""
        let nestedTimer = answerNextAlert("删除", read: { nestedText = $0 })
        await perform("删除文件夹，保留内容…", on: nested.title)
        nestedTimer.invalidate()
        let nestedGone = await IntegrationRunner.waitFor {
            folder(nested.id) == nil && store.tab(third.id)?.folderID == parent.id
        }
        let deleteTimer = answerNextAlert("删除")
        await perform("删除文件夹，保留内容…", on: parentTitle)
        deleteTimer.invalidate()
        let lifted = await IntegrationRunner.waitFor { folder(parent.id) == nil }
        check(
            "Folder delete prompt counts what moves, to the top level or one level up, and cancel keeps it",
            kept && topText.contains("删除「\(parentTitle)」？")
                && topText.contains("其中 3 个标签和 2 个子文件夹会移到侧栏顶层，不会被关闭。")
                && nestedText.contains("其中 1 个标签会移到上一级，不会被关闭。"))
        check(
            "Confirming a folder delete lifts its tabs and sub-folders without closing them",
            nestedGone && lifted && [first.id, second.id, third.id].allSatisfy { store.tab($0) != nil }
                && [first.id, second.id, third.id].allSatisfy { store.tab($0)?.folderID == nil }
                && subfolder != nil && subfolder.flatMap { folder($0.id) }?.parentID == nil)
    }

    /// The list's one selected well: its frame and its list's frame, both in window coordinates.
    /// nil when the list is not in the window at all.
    private static func selectionWell(in window: NSWindow) -> (rect: NSRect, list: NSRect, hidden: Bool)? {
        guard let list = sidebarScroll(in: window)?.contentView,
            let well = list.subviews.first(where: { $0.identifier?.rawValue == InterfaceID.sidebarSelectionBlock })
        else { return nil }
        return (well.convert(well.bounds, to: nil), list.convert(list.bounds, to: nil), well.isHidden)
    }

    /// True when the well is centered on the label, as tall as a list row, and as wide as the list.
    private static func wellSits(on title: String, in window: NSWindow) -> Bool {
        guard let well = selectionWell(in: window), !well.hidden,
            let label = control(title, role: .button, in: window)?.accessibilityFrame?()
        else { return false }
        let rect = well.rect
        let labelRect = window.convertFromScreen(label)
        let width = well.list
        return abs(rect.midY - labelRect.midY) <= 1.5 && abs(rect.height - 36) <= 1
            && abs(rect.minX - width.minX) <= 1.5 && abs(rect.maxX - width.maxX) <= 1.5
    }

    /// Require both white strokes and their dark surround across a title patch, away from either icon.
    private static func hasWhiteSidebarTitle(_ title: String, in window: NSWindow) -> Bool {
        guard let frame = control(title, role: .button, in: window)?.accessibilityFrame?() else { return false }
        let patch = NSRect(x: frame.minX + 40, y: frame.midY - 7, width: min(40, frame.width - 40), height: 14)
        guard patch.width > 0, let image = SidebarTitleComparison.capture(patch, in: window) else { return false }
        return SidebarTitleComparison.hasWhiteStrokes(in: image)
    }

    /// Exercise the shared list well and the separately hosted Favorite tile across selection changes.
    private static func checkSelectionWell(
        store: BrowserStore, window: NSWindow, output: URL, record: (ArcVerificationCheck) -> Void
    ) async {
        let space = store.state.currentSpaceID
        let profile = store.state.currentSpace.profileID
        let prefix = "https://well.example.test/"
        let ruleColor = "C3EBDD"
        let originalWidth = store.state.sidebarWidth
        let previousTab = store.selectedTab?.id
        let wasCollapsed = store.state.currentSpace.pinnedSectionCollapsed
        func tab(_ name: String, url: String = "about:blank", location: TabLocation = .pinned) -> BrowserTab {
            var tab = BrowserTab(
                spaceID: space, profileID: profile, title: name, url: url, location: location)
            tab.customTitle = name
            return tab
        }
        func hasFill(_ tab: BrowserTab, _ hex: String) -> Bool {
            sidebarAppearance(tab, in: window, matching: hex)?.matchesColor == true
        }
        let first = tab("任务中心管理系统")
        let second = tab("字典配置与项目权限管理系统的浏览记录以及最近修改的任务清单")
        let plain = tab("Well plain")
        var styled = tab("Well styled", url: prefix + "row")
        styled.tagged = true
        let tile = tab("Well favorite", url: prefix + "tile", location: .favorite)
        let tabs = [first, second, plain, styled, tile]
        func button(_ tab: BrowserTab) -> AnyObject? {
            control(InterfaceID.sidebarTab(tab.id), role: .button, in: window)
        }
        func result(
            _ slug: String, _ name: String, _ passed: Bool, title: String, expected: String,
            observed: String = "", comparison: SidebarTitleComparison? = nil
        ) {
            let well = selectionWell(in: window)
            let geometry = well.map {
                String(format: "列表宽 %.1f pt，高亮宽 %.1f pt，高亮%@",
                       $0.list.width, $0.rect.width, $0.hidden ? "隐藏" : "可见")
            } ?? "未找到列表高亮"
            var item = ArcVerificationCheck(name: name, passed: passed, expected: expected,
                observed: [title, geometry, observed].filter { !$0.isEmpty }.joined(separator: " · "))
            if !passed {
                var files: [String] = []
                func save(_ image: CGImage?, _ part: String) {
                    guard let image, let png = NSBitmapImageRep(cgImage: image)
                        .representation(using: .png, properties: [:]) else { return }
                    let filename = "\(slug)-\(part).png"
                    do {
                        try png.write(to: output.deletingLastPathComponent().appendingPathComponent(filename))
                        files.append(filename)
                    } catch { item.error = error.localizedDescription }
                }
                if var frame = control(title, role: .button, in: window)?.accessibilityFrame?() {
                    if let well, title != tile.title {
                        let list = window.convertToScreen(well.list)
                        frame.origin.x = list.minX
                        frame.size.width = list.width
                    }
                    save(SidebarTitleComparison.capture(frame, in: window), "row")
                } else if let well {
                    save(SidebarTitleComparison.capture(window.convertToScreen(well.list), in: window), "list")
                }
                if let comparison {
                    save(comparison.expected, "expected")
                    save(comparison.actual, "actual")
                    if let difference = comparison.difference() {
                        save(difference, "diff")
                        save(comparison.sheet(title: title, difference: difference), "comparison")
                    }
                }
                item.artifacts = files
            }
            record(item)
        }
        func typography(_ slug: String, tab: BrowserTab, selected: Bool) {
            let frame = button(tab)?.accessibilityFrame?()
            let comparison = frame.flatMap { frame in
                SidebarTitleComparison(title: tab.title, selected: selected, button: frame, in: window)
            }
            result(slug, "Chinese sidebar title matches its " + (selected ? "selected bold white" : "resting regular")
                    + " reference (" + tab.title + ")", comparison?.passed == true, title: tab.title,
                   expected: selected ? "深紫底白色粗体，按当前可用宽度单行显示" : "常规字重",
                   observed: comparison?.observed ?? "缺少标题或参考图", comparison: comparison)
        }
        store.change { state in
            state.tabs.append(contentsOf: tabs)
            state.tabStyleRules =
                (state.tabStyleRules ?? []) + [
                    TabStyleRule(urlPrefix: prefix, backgroundHex: ruleColor, iconPrefix: nil)!
                ]
            state.select(first.id)
            if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                state.spaces[i].pinnedSectionCollapsed = false
            }
        }
        defer {
            store.change { state in
                state.tabStyleRules?.removeAll { $0.urlPrefix.hasPrefix(prefix) }
                for tab in tabs { state.remove(tab.id) }
                state.sidebarWidth = originalWidth
                if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                    state.spaces[i].pinnedSectionCollapsed = wasCollapsed
                }
                if let previousTab { state.select(previousTab) }
            }
        }
        store.revealSearchSelection(first.id)
        _ = await IntegrationRunner.waitFor { hittable(first.title, in: window) }
        let recreated = await recreateSidebar(store: store, window: window)
        let opened = await IntegrationRunner.waitFor {
            wellSits(on: first.title, in: window) && hasFill(first, SidebarTitleComparison.selectedHex)
                && hasWhiteSidebarTitle(first.title, in: window)
        }
        result("first-layout", "The restored selection spans the list on first layout", recreated && opened,
               title: first.title, expected: "首次布局时，36 pt 高的紫底铺满整行")
        typography("short-selected", tab: first, selected: true)

        let before = selectionWell(in: window)?.list.width
        store.change { $0.sidebarWidth = Double(ReplicaTheme.sidebarMaximum) }
        let resized = await IntegrationRunner.waitFor {
            guard let before, let after = selectionWell(in: window)?.list.width else { return false }
            return after > before + 1 && wellSits(on: first.title, in: window)
        }
        result("wide", "Widening the sidebar keeps the well as wide as the list without reselecting",
               resized, title: first.title, expected: "放宽侧栏后高亮与列表等宽")
        store.change { $0.sidebarWidth = originalWidth }
        let restored = await IntegrationRunner.waitFor {
            selectionWell(in: window)?.list.width == before && wellSits(on: first.title, in: window)
        }
        result("restore-width", "Restoring the sidebar width leaves the well aligned",
               restored, title: first.title, expected: "还原宽度后高亮与列表等宽")

        store.change { $0.sidebarWidth = Double(ReplicaTheme.sidebarMinimum) }
        store.select(second.id)
        let moved = await IntegrationRunner.waitFor {
            guard wellSits(on: second.title, in: window), hasFill(second, SidebarTitleComparison.selectedHex),
                // Sample the icon-to-title gap on both rows, clear of the longer Chinese title.
                let previous = rowFill(first, in: window, leadingOffset: 20),
                let resting = rowFill(plain, in: window, leadingOffset: 20)
            else { return false }
            return abs(previous.r - resting.r) < 0.02 && abs(previous.g - resting.g) < 0.02
                && abs(previous.b - resting.b) < 0.02
        }
        result("narrow", "A narrow sidebar shows one full-width selection on the long title", moved,
               title: second.title, expected: "窄侧栏中长标题单行截断，紫底从旧行移至新行")
        typography("long-selected", tab: second, selected: true)
        typography("short-resting", tab: first, selected: false)

        func selectionState(_ selected: BrowserTab, other: BrowserTab) -> (matches: Bool, detail: String) {
            let page = store.activeController
            let mounted = page?.id == selected.id && page?.renderView.window === window
                && page?.renderView.isHiddenOrHasHiddenAncestor == false
            let activeAX = button(selected)?.isAccessibilitySelected?()
            let otherAX = button(other)?.isAccessibilitySelected?()
            let well = wellSits(on: selected.title, in: window)
            let fill = hasFill(selected, SidebarTitleComparison.selectedHex)
            let oldFill = hasFill(other, SidebarTitleComparison.selectedHex)
            func flag(_ value: Bool?) -> String { value.map { $0 ? "是" : "否" } ?? "缺失" }
            return (mounted && activeAX == true && otherAX == false && well && fill && !oldFill,
                    "页面挂载 \(flag(mounted))，目标行/另一行 AX 选中 \(flag(activeAX))/\(flag(otherAX))，高亮对齐 \(flag(well))，紫底 \(flag(fill))/\(flag(oldFill))")
        }
        let clickPoint = hittableButtonPoint(first.title, in: window)
        if let clickPoint { try? IntegrationRunner.postClick(at: clickPoint, in: window) }
        let clickSelected = await IntegrationRunner.waitFor { selectionState(first, other: second).matches }
        result("click", "Click selects only the clicked tab in the page, accessibility tree and sidebar",
               clickPoint != nil && clickSelected, title: first.title, expected: "鼠标选择短标题，三个位置均指向该标签",
               observed: "命中行 \(clickPoint != nil)，" + selectionState(first, other: second).detail)
        let hoverPoint = hittableButtonPoint(second.title, in: window)
        func hoverSecond() async -> Bool {
            guard let hoverPoint, let move = warpPointer(to: hoverPoint, in: window) else { return false }
            defer { restorePointer(move.original, ifStillAt: move.target) }
            return await IntegrationRunner.waitFor { store.sidebarPreviewTabID == second.id }
        }
        let hovered = await hoverSecond()
        let hoverState = selectionState(first, other: second)
        result("hover", "Hovering an untagged tab previews it while the original tab stays selected",
               clickSelected && hovered && hoverState.matches, title: first.title,
               expected: "未标记长标题触发悬停预览，短标题继续选中",
               observed: "命中行 \(hoverPoint != nil)，允许预览 \(store.pointerCanRestToActivate())，预览出现 \(hovered)，" + hoverState.detail)
        let shortcut = performCommandKey("\t", modifiers: .control)
        let keyed = await IntegrationRunner.waitFor { selectionState(second, other: first).matches }
        result("keyboard", "Control-Tab moves the page, accessibility selection and purple fill together",
               clickSelected && shortcut && keyed, title: second.title, expected: "键盘选择长标题，短标题恢复未选中",
               observed: "快捷键匹配 \(shortcut)，" + selectionState(second, other: first).detail)
        store.change { $0.sidebarWidth = originalWidth }

        store.select(styled.id)
        let styledSelected = await IntegrationRunner.waitFor {
            wellSits(on: styled.title, in: window) && hasFill(styled, SidebarTitleComparison.selectedHex)
                && hasWhiteSidebarTitle(styled.title, in: window) && sidebarTagMarkVisible(styled, in: window)
        }
        result("tag", "A selected URL-styled row shows the purple well, white title and Tag", styledSelected,
               title: styled.title, expected: "紫底、白字、Tag 同时可见")

        store.select(tile.id)
        let tileSelected = await IntegrationRunner.waitFor {
            selectionWell(in: window)?.hidden == true && hasFill(tile, SidebarTitleComparison.selectedHex)
                && hasFill(styled, ruleColor)
        }
        result("favorite", "Selecting a Favorite moves the purple fill to the tile and restores the row's URL color",
               tileSelected, title: tile.title, expected: "收藏块呈紫色，列表恢复网址配色")

        let members = [first, second, plain]
        store.change { $0.openSplit(members.map(\.id)) }
        let title = members.map(\.title).joined(separator: " / ")
        let groupSelected = await IntegrationRunner.waitFor {
            wellSits(on: title, in: window) && hasWhiteSidebarTitle(title, in: window) && hasFill(tile, ruleColor)
        }
        result("split", "Selecting a split group moves the well onto its white title and restores the Favorite",
               groupSelected, title: title, expected: "分屏组白字紫底，收藏块恢复网址配色")
    }

    /// Opening a folder slides its rows in, and the list still ends where it is restored to.
    private static func checkRowSlide(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let space = store.state.currentSpaceID
        let profile = store.state.currentSpace.profileID
        var folder = TabFolder(spaceID: space, title: "Slide folder")
        folder.collapsed = true
        var ids: [UUID] = []
        store.change { state in
            for i in 0..<30 {
                var filler = BrowserTab(
                    spaceID: space, profileID: profile, title: "Slide filler \(i)", url: "about:blank",
                    location: .pinned)
                filler.sortIndex = i
                ids.append(filler.id)
                state.tabs.append(filler)
            }
            state.folders.append(folder)
            for i in 0..<3 {
                var tab = BrowserTab(
                    spaceID: space, profileID: profile, title: "Slide held \(i)", url: "about:blank",
                    location: .pinned)
                tab.folderID = folder.id
                tab.sortIndex = 40 + i
                ids.append(tab.id)
                state.tabs.append(tab)
            }
            if let i = state.spaces.firstIndex(where: { $0.id == space }) {
                state.spaces[i].pinnedSectionCollapsed = false
            }
        }
        defer {
            store.change { state in
                for id in ids { state.remove(id) }
                state.folders.removeAll { $0.id == folder.id }
            }
        }
        store.revealFolder(folder.id)
        func offset() -> CGFloat { sidebarScroll(in: window)?.contentView.bounds.minY ?? -1 }
        func folderY() -> CGFloat? {
            guard let frame = control(folder.title, role: .button, in: window)?.accessibilityFrame?() else {
                return nil
            }
            return window.convertFromScreen(frame).midY
        }
        let ready = await IntegrationRunner.waitFor { hittable(folder.title, in: window) }
        try? await Task.sleep(for: .milliseconds(200))
        let name = "Opening a folder slides its rows in and the list stays where it was"
        guard let table = sidebarScroll(in: window)?.documentView as? NSTableView else {
            check(name, false)
            return
        }
        let before = table.frame.height
        let rowsBefore = table.numberOfRows
        let startOffset = offset()
        let startY = folderY()
        // AppKit can deliver several animation frames between two timer ticks.
        var heights: [CGFloat] = []
        let observation = NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification, object: table, queue: .main
        ) { _ in
            MainActor.assumeIsolated { heights.append(table.frame.height) }
        }
        defer { NotificationCenter.default.removeObserver(observation) }
        store.change { $0.setFolderCollapsed([folder.id], false) }
        try? await Task.sleep(for: .milliseconds(480))
        let after = table.frame.height
        let rowsAfter = table.numberOfRows
        let keptOffset = abs(offset() - startOffset) <= 1.5
        let keptRow: Bool = {
            guard let startY, let endY = folderY() else { return false }
            return abs(startY - endY) <= 1.5
        }()
        // With「减少动态效果」the rows are simply redrawn in place.
        let slid =
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            || heights.contains { $0 > before && $0 < after }
        let stayed = ready && after > before + 100 && keptOffset && keptRow && rowsAfter == rowsBefore + 3 && slid
        if !stayed {
            print(
                "Sidebar folder slide:", ready, slid, "heights", before, heights, after, "rows", rowsBefore,
                rowsAfter, "offset", startOffset, offset(), "folder", startY as Any, folderY() as Any)
        }
        check(name, stayed)
    }

    private static func copySidebarLink(_ tab: BrowserTab, in window: NSWindow) async -> Bool {
        let title = BrowserCommands.definition(.copyLink).title
        guard
            let menu = await sidebarMenu(
                tab.title, containing: title, in: window, identifier: InterfaceID.sidebarTab(tab.id)),
            menu.items.first?.title == title
        else { return false }
        return await verifyCopy(matching: tab.url) {
            menu.performActionForItem(at: 0)
            return true
        }
    }

    /// The Markdown entry sits directly after the plain copy item in the same sidebar menu.
    private static func copySidebarMarkdownLink(_ tab: BrowserTab, in window: NSWindow) async -> Bool {
        let title = BrowserCommands.definition(.copyMarkdownLink).title
        guard let expected = MarkdownLink.text(title: tab.title, url: tab.url),
            let menu = await sidebarMenu(
                tab.title, containing: title, in: window, identifier: InterfaceID.sidebarTab(tab.id)),
            let index = menu.items.firstIndex(where: { $0.title == title })
        else { return false }
        return await verifyCopy(matching: expected) {
            menu.performActionForItem(at: index)
            return true
        }
    }

    private static func sidebarAppearance(_ tab: BrowserTab, in window: NSWindow, matching hex: String)
        -> (value: String, matchesColor: Bool)?
    {
        guard let button = control(tab.title, role: .button, in: window),
            let frame = button.accessibilityFrame?(), let view = window.contentView
        else { return nil }
        let readValue: (() -> Any?)? = button.accessibilityValue
        // Favorites expose the whole tile. List buttons expose the label inside the row padding.
        let y = tab.location == .favorite ? frame.minY + 5 : frame.minY - 4
        let point = window.convertPoint(fromScreen: NSPoint(x: frame.midX, y: y))
        return (
            readValue?() as? String ?? "",
            windowColor(window, at: view.convert(point, from: nil), matches: hex)
        )
    }

    /// The tag is the leading tick, not the row fill. URL styles still sample the surface.
    private static func sidebarTagMarkVisible(_ tab: BrowserTab, in window: NSWindow) -> Bool {
        guard let mark = view(identifier: InterfaceID.sidebarTag(tab.id), in: window),
            mark.bounds.width >= 3, mark.bounds.height >= 8, let content = window.contentView
        else { return false }
        let center = mark.convert(CGPoint(x: mark.bounds.midX, y: mark.bounds.midY), to: content)
        return windowColor(window, at: center, matches: SidebarTabChrome.tagHex)
    }

    private static func setSidebarTag(_ tagged: Bool, on tab: BrowserTab, in window: NSWindow) async -> Bool {
        let title = tagged ? "添加 Tag" : "移除 Tag"
        guard
            let menu = await sidebarMenu(
                tab.title, containing: title, in: window, identifier: InterfaceID.sidebarTab(tab.id)),
            let item = menu.item(withTitle: title), item.isEnabled, item.image != nil
        else { return false }
        menu.performActionForItem(at: menu.index(of: item))
        var accessible = false
        var highlighted = false
        let updated = await IntegrationRunner.waitFor {
            guard let button = control(tab.title, role: .button, in: window) else { return false }
            let readValue: (() -> Any?)? = button.accessibilityValue
            accessible = (readValue?() as? String ?? "").contains("已标记")
            highlighted = sidebarTagMarkVisible(tab, in: window)
            return accessible == tagged && highlighted == tagged
        }
        if !updated {
            print(
                "Sidebar Tag fixture:", tab.location.rawValue, "expected", tagged, "AX", accessible,
                "highlight", highlighted)
        }
        return updated
    }

    static func checkFailedReload(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let server = GapProbeServer()
        let origin = "http://127.0.0.1:\(try server.start())"
        defer { server.stop() }
        guard let root = window.contentView,
            let page = store.makeTransientController(profileID: store.state.currentSpace.profileID) as? WebController
        else { throw StateError.invalid("Missing reload fixture") }
        let pane = NSHostingView(rootView: BrowserPane(controller: page))
        pane.frame = root.bounds
        root.addSubview(pane)
        defer {
            pane.removeFromSuperview()
            page.dispose()
        }
        pane.layoutSubtreeIfNeeded()

        for command: BrowserCommandID? in [nil, .reload, .reloadFromOrigin] {
            let entry = command?.rawValue ?? "error page action"
            let path = "/retry/" + (command?.rawValue ?? "initial")
            let address = origin + path + "?tenant=fixture#detail"
            server.offline = true
            page.load(address)
            guard await IntegrationRunner.waitFor({ page.failure != nil && !page.web.isLoading && server.seen(path) })
            else { throw StateError.invalid("Missing navigation failure for \(entry)") }
            if command == nil {
                check("A first-load failure enables both reload commands before any page commits",
                    page.pageAction(.reload)?.enabled == true && page.pageAction(.reloadFromOrigin)?.enabled == true)
            }
            server.offline = false
            let attempts = server.recordedPaths().filter { $0 == path }.count
            let enabled: Bool
            if let command {
                let action = page.pageAction(command)
                enabled = action?.enabled == true
                if enabled { action?.perform() }
            } else if ArcReplicaApplication.checkingHeadlessRuntime {
                // Hidden SwiftUI windows expose no AX buttons. Invoke the same action as the pane.
                pane.rootView.retry()
                enabled = true
            } else {
                enabled = await press(InterfaceID.retryPage, in: window)
            }
            let loaded = await IntegrationRunner.waitFor {
                page.failure == nil && !page.web.isLoading && page.web.title == "gap-probe"
                    && page.web.url?.absoluteString == address
                    && server.recordedPaths().filter { $0 == path }.count == attempts + 1
            }
            check("The \(entry) retries the failed request once with its query and fragment", enabled && loaded)
        }
    }

    private static func checkSidebarKeepActive(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        let selection = store.selectedTab?.id
        let space = store.state.currentSpace
        let path = "/keep-active"
        var pin = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "Keep Active fixture",
            url: "http://127.0.0.1:\(port)\(path)", location: .pinned, now: .distantPast)
        pin.customTitle = pin.title
        pin.suspended = true
        store.change { $0.tabs.append(pin) }
        defer { store.change { $0.remove(pin.id) } }

        func click(_ title: String) async -> Bool {
            if ArcReplicaApplication.checkingHeadlessRuntime {
                return store.perform(.toggleKeepActive, target: pin.id)
            }
            guard let menu = await sidebarMenu(
                pin.title, containing: title, in: window, identifier: InterfaceID.sidebarTab(pin.id)),
                let item = menu.item(withTitle: title), item.isEnabled, item.image != nil
            else { return false }
            menu.performActionForItem(at: menu.index(of: item))
            return true
        }
        let enabled = await click("保持Active")
        let loaded = await IntegrationRunner.waitFor {
            server.seen(path) && store.controllers[pin.id]?.loading == false
        }
        let kept = store.controllers[pin.id] as? WebController
        store.trimControllers()
        check("Keep Active loads a closed pin in the background and keeps its web view running",
            enabled && loaded && kept?.keepsRunningWhenIdle == true && kept?.web.isHidden == false
                && kept?.web.configuration.preferences.inactiveSchedulingPolicy == WKPreferences.InactiveSchedulingPolicy.none
                && store.controllers[pin.id] === kept && store.selectedTab?.id == selection)
        if let kept {
            let before = server.recordedPaths().filter { $0 == path }.count
            kept.webViewWebContentProcessDidTerminate(kept.web)
            let recovered = await IntegrationRunner.waitFor {
                server.recordedPaths().filter { $0 == path }.count > before && !kept.loading
            }
            check("A Keep Active background page replays its request after the process termination callback",
                recovered && store.selectedTab?.id == selection)
            let attempts = server.recordedPaths().filter { $0 == path }.count
            kept.webViewWebContentProcessDidTerminate(kept.web)
            kept.applyPageActivity(applicationActive: NSApp.isActive)
            check("A second termination stays stopped until an explicit reload",
                kept.failure != nil && store.activityDetails(for: pin, now: Date()).status == "已停止")
            kept.reload()
            let manual = await IntegrationRunner.waitFor {
                server.recordedPaths().filter { $0 == path }.count > attempts && !kept.loading
            }
            check("Manual reload starts a fresh recovery attempt", manual && kept.failure == nil)
        }
        let disabled = await click("取消保持Active")
        check("Turning Keep Active off restores normal WebKit scheduling",
            disabled && store.tab(pin.id)?.isKeptActive == false && kept?.keepsRunningWhenIdle == false
                && (kept?.isDisposed == true
                    || kept?.web.configuration.preferences.inactiveSchedulingPolicy == WKPreferences().inactiveSchedulingPolicy))
    }

    private static func checkSidebarTabCommands(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let space = store.state.currentSpace
        let folder = TabFolder(spaceID: space.id, title: "Shortcut pin folder fixture")
        func fixture(_ location: TabLocation) -> BrowserTab {
            let name = location.rawValue
            return BrowserTab(
                spaceID: space.id, profileID: space.profileID, title: "Sidebar \(name) link fixture",
                url: "https://sidebar.example.test/\(name)/page?query=full#section", location: location)
        }
        let today = fixture(.today)
        let favorite = fixture(.favorite)
        var pinned = fixture(.pinned)
        pinned.folderID = folder.id
        let previousTab = store.selectedTab?.id
        store.change {
            $0.folders.append(folder)
            $0.tabs.append(contentsOf: [today, favorite, pinned])
            $0.select(today.id)
        }
        defer {
            store.change {
                for id in [today.id, favorite.id, pinned.id] { $0.remove(id) }
                $0.folders.removeAll { $0.id == folder.id }
                if let previousTab { $0.select(previousTab) }
            }
        }

        let copiedPinned = await copySidebarLink(pinned, in: window)
        let copiedFavorite = await copySidebarLink(favorite, in: window)
        check(
            "Pinned and Favorites menus copy the complete background link without selecting it",
            copiedPinned && copiedFavorite && store.selectedTab?.id == today.id)
        store.select(favorite.id)
        let copiedToday = await copySidebarLink(today, in: window)
        check(
            "Today menu copies the complete background link without selecting it",
            copiedToday && store.selectedTab?.id == favorite.id)
        let markdownPinned = await copySidebarMarkdownLink(pinned, in: window)
        check(
            "The sidebar menu copies a Markdown link whose label and destination both escape",
            markdownPinned
                && store.tab(pinned.id)?.url
                    == "https://sidebar.example.test/pinned/page?query=full#section"
                && store.selectedTab?.id == favorite.id)

        let taggedPinned = await setSidebarTag(true, on: pinned, in: window)
        let taggedToday = await setSidebarTag(true, on: today, in: window)
        check(
            "Tagging background Pinned and Today rows highlights both while leaving the selected Favorite unmarked",
            taggedPinned && taggedToday && store.tab(pinned.id)?.isTagged == true
                && store.tab(today.id)?.isTagged == true
                && store.tab(favorite.id)?.isTagged == false && store.selectedTab?.id == favorite.id)
        let taggedFavorite = await setSidebarTag(true, on: favorite, in: window)
        let removedPinned = await setSidebarTag(false, on: pinned, in: window)
        check(
            "Favorites can be highlighted and removing a folder tab's Tag clears only that row",
            taggedFavorite && removedPinned && store.tab(pinned.id)?.isTagged == false
                && store.tab(today.id)?.isTagged == true && store.tab(favorite.id)?.isTagged == true
                && store.selectedTab?.id == favorite.id)

        _ = performCommandKey("d")
        store.select(pinned.id)
        _ = performCommandKey("d")
        check(
            "Command-D leaves Favorites and pinned folders alone",
            store.tab(favorite.id)?.location == .favorite && store.tab(pinned.id)?.folderID == folder.id)

        store.select(today.id)
        let tabCount = store.state.tabs.count
        let dispatched = performCommandKey("d")
        let pinnedTab = store.tab(today.id)
        let moved =
            store.selectedTab?.id == today.id && store.state.tabs.count == tabCount
            && pinnedTab?.location == .pinned && pinnedTab?.pinnedURL == today.url
            && pinnedTab?.url == today.url
        check("Command-D dispatches through the app menu", dispatched)
        check("Command-D moves the selected Today tab to Pinned without changing its identity or URL", moved)
        let pinnedRow =
            moved
            ? await sidebarMenu(
                today.title, containing: "取消固定并移到 Today", in: window,
                identifier: InterfaceID.sidebarTab(today.id))
            : nil
        check("The shortcut-pinned tab has the Pinned sidebar menu", pinnedRow != nil)
    }

    /// Exercise WebKit's synchronous exception boundary on an actual suspended loopback page.
    private static func checkSuspendedPage(
        _ tab: BrowserTab, store: BrowserStore, check: (String, Bool) -> Void
    ) async {
        guard let page = store.controllers[tab.id] as? WebController else {
            check("The suspension fixture has a live controller", false)
            return
        }
        let budget = store.visitBudget(for: tab.id)
        let resting = Date().addingTimeInterval(-(budget.live + budget.inactive) / 2)
        func visit(_ date: Date) {
            store.change { state in
                guard let index = state.tabs.firstIndex(where: { $0.id == tab.id }) else { return }
                state.tabs[index].lastUsedAt = date
            }
            page.applyPageActivity(applicationActive: false)
        }
        visit(resting)
        let suspended = await IntegrationRunner.waitFor(timeout: .seconds(6)) {
            page.activityDetails(for: tab, now: Date()).status == "已挂起"
        }
        check("A resting page completes real WebKit suspension", suspended)
        if suspended {
            func rejected(_ call: (inout NSString?) -> Bool) -> Bool {
                var failure: NSString?
                return !call(&failure) && (failure as String?)?.localizedCaseInsensitiveContains("suspended") == true
            }
            check("A suspended page rejects pause and play without unwinding through Swift",
                rejected { ARWebSetAnimationsPaused(page.web, true, {}, &$0) }
                    && rejected { ARWebSetAnimationsPaused(page.web, false, {}, &$0) })
            check("A suspended page rejects media changes without unwinding through Swift",
                rejected { ARWebSetMediaSuspended(page.web, true, &$0) }
                    && rejected { ARWebSetMediaSuspended(page.web, false, &$0) })
        }
        visit(Date())
        var calls = 0
        page.performOnLivePage { calls += 1 }
        page.performOnLivePage { calls += 1 }
        let resumed = await IntegrationRunner.waitFor { calls == 2 }
        let result = await invokeWebScript(on: page.web, "return document.readyState", contentWorld: .defaultClient)
        check("Resume drains both waiters once and restores scripting in the same document",
            resumed && calls == 2 && result as? String == "complete" && page.web.url?.absoluteString == tab.url)
    }

    /// Proves the startup delay with the same scheduler the app uses. The diagnostic launch
    /// itself does not arm that scheduler.
    private static func checkTaggedPageLoads(store: BrowserStore, check: (String, Bool) -> Void) async {
        let server = GapProbeServer()
        do {
            let port = try server.start()
            defer { server.stop() }
            let origin = "http://127.0.0.1:\(port)"
            let space = store.state.currentSpace
            let previous = store.selectedTab?.id
            let history = store.state.history.map(\.url)
            let folder = TabFolder(spaceID: space.id, title: "Tagged preload folder")
            func page(_ name: String, _ path: String, _ location: TabLocation) -> BrowserTab {
                BrowserTab(
                    spaceID: space.id, profileID: space.profileID, title: name, url: origin + path,
                    location: location)
            }
            var folderPin = page("Tagged folder pin", "/tagged-folder", .pinned)
            folderPin.folderID = folder.id
            folderPin.tagged = true
            var closed = page("Tagged closed pin", "/tagged-closed", .pinned)
            closed.tagged = true
            closed.suspended = true
            var today = page("Tagged today page", "/tagged-today", .today)
            today.tagged = true
            var favorite = page("Tagged favorite page", "/tagged-favorite", .favorite)
            favorite.tagged = true
            var blank = page("Tagged blank page", "/unused-blank", .pinned)
            blank.url = "about:blank"
            blank.tagged = true
            let plain = page("Untagged open page", "/untagged-open", .pinned)
            var awayID: UUID?
            var remoteID: UUID?
            store.change { state in
                state.folders.append(folder)
                let away = state.addSpace(title: "Tagged preload space", profileID: space.profileID)
                awayID = away
                var remote = BrowserTab(
                    spaceID: away, profileID: space.profileID, title: "Tagged other space",
                    url: origin + "/tagged-remote", location: .pinned)
                remote.tagged = true
                remoteID = remote.id
                state.tabs.append(contentsOf: [folderPin, closed, today, favorite, blank, plain, remote])
                state.switchSpace(space.id)
                if let previous { state.select(previous) }
            }
            defer {
                store.cancelBackgroundLoads()
                let ids = [folderPin.id, closed.id, today.id, favorite.id, blank.id, plain.id, remoteID]
                store.change { state in
                    for id in ids.compactMap({ $0 }) { state.remove(id) }
                    state.folders.removeAll { $0.id == folder.id }
                    if let awayID { state.deleteSpace(awayID) }
                    if let previous { state.select(previous) }
                }
                for id in ids.compactMap({ $0 }) { store.controllers.removeValue(forKey: id)?.dispose() }
            }
            guard let remoteID else {
                check("Tagged preload fixture created the other Space", false)
                return
            }
            let originalStrain = store.systemStrain
            let originalTiming = store.state.pageActivityTiming
            defer {
                store.systemStrain = originalStrain
                store.change { $0.pageActivityTiming = originalTiming }
            }
            store.systemStrain = .strained
            let started = ContinuousClock.now
            store.scheduleBackgroundLoads()
            try await Task.sleep(for: .milliseconds(400))
            let waiting =
                store.controllers[folderPin.id] == nil && store.controllers[closed.id] == nil
                && !server.seen("/tagged-folder")
            try await Task.sleep(for: .milliseconds(800))
            check("Pressure pauses tagged preloads after the launch delay",
                store.controllers[folderPin.id] == nil && !server.seen("/tagged-folder"))
            store.systemStrain = .calm
            let firstBatch = [folderPin.id, today.id, favorite.id].allSatisfy { store.controllers[$0] != nil }
            check("Pressure relief starts three local pages before the remote Tag",
                firstBatch && store.controllers[remoteID] == nil)
            let required = [
                "/tagged-folder", "/tagged-today", "/tagged-favorite", "/tagged-remote",
            ]
            let loaded = await IntegrationRunner.waitFor(timeout: .seconds(8)) {
                required.allSatisfy(server.seen) && store.controllers[remoteID]?.loading == false
            }
            if !loaded {
                let missing = required.filter { !server.seen($0) }
                fputs("Tagged preload missing \(missing) seen \(server.recordedPaths())\n", stderr)
            }
            let elapsed = started.duration(to: .now)
            store.trimControllers()
            check("Tagged websites stay unloaded during the first part of the delay", waiting)
            check(
                "Tagged websites in a folder, Today, Favorites and another Space load after one second",
                loaded && elapsed >= .milliseconds(900))
            check(
                "Closed pins, untagged pages and tagged blank pages are not requested",
                !server.seen("/tagged-closed") && !server.seen("/untagged-open") && store.controllers[blank.id] == nil
                    && store.controllers[plain.id] == nil)
            check(
                "Preloading leaves the selected tab, Space, closed pin, and history alone",
                store.selectedTab?.id == previous && store.state.currentSpaceID == space.id
                    && store.tab(closed.id)?.suspended == true && store.tab(closed.id)?.isTagged == true
                    && store.state.history.map(\.url) == history)
            let recent = [folderPin.id, today.id, favorite.id, remoteID].allSatisfy {
                store.controllers[$0]?.isDisposed == false
            }
            check(
                "Preloading preserves recency and leaves closed pins unloaded with their Tag intact",
                recent && store.controllers[closed.id] == nil && store.tab(closed.id)?.isTagged == true
                    && store.tab(folderPin.id)?.lastUsedAt == folderPin.lastUsedAt)
            if ArcReplicaApplication.checkingHeadlessRuntime {
                await checkSuspendedPage(folderPin, store: store, check: check)
            }
            let menu = NSApp.mainMenu?.items.compactMap(\.submenu).first { menu in
                menu.items.contains { $0.browserCommand == .tabActivity }
            }
            let opened = activate(.tabActivity, in: menu)
            check("The browser menu dispatches Task Manager", opened && store.library == .activity)
            let ready: Bool
            if ArcReplicaApplication.checkingHeadlessRuntime {
                let view = NSHostingView(rootView: LibraryView(store: store, page: .activity))
                view.frame = NSRect(x: 0, y: 0, width: 860, height: 590)
                view.layoutSubtreeIfNeeded()
                ready = view.fittingSize.height > 0
            } else {
                ready = await IntegrationRunner.waitFor {
                    guard let sheet = store.workspaceWindow?.attachedSheet else { return false }
                    return identified("library.tab-activity", in: sheet) != nil
                }
            }
            check("The activity table lays out in the library", ready)
            check("Task Manager inspects a closed tab without creating a renderer",
                store.controllers[closed.id] == nil && store.activityDetails(for: closed, now: Date()).status == "已关闭")
            store.library = nil
            _ = await IntegrationRunner.waitFor { store.workspaceWindow?.attachedSheet == nil }
            if ArcReplicaApplication.checkingHeadlessRuntime {
                store.change { state in
                    state.pageActivityTiming = PageActivityPolicy.Timing(
                        liveInterval: 1, inactiveInterval: 2, criticalLive: 0.2, criticalInactive: 1.5,
                        criticalColdLive: 0.2, criticalColdInactive: 1.5)
                    for i in state.tabs.indices { state.tabs[i].lastUsedAt = Date() }
                }
                store.systemStrain = .critical
                let rested = await IntegrationRunner.waitFor {
                    let details = store.activityDetails(for: folderPin, now: Date())
                    return details.status == "已挂起" || details.status == "暂停渲染"
                }
                let evicted = await IntegrationRunner.waitFor {
                    store.controllers[folderPin.id] == nil && store.controllers[remoteID] == nil
                }
                check("The shared clock rests and evicts expired Tags without another edit",
                    rested && evicted && store.activityDetails(for: folderPin, now: Date()).status == "已回收")
            }
        } catch {
            check("Tagged page load exception: \(error.localizedDescription)", false)
        }
    }

    private static func removeClosedPin(_ title: String, in window: NSWindow) async -> Bool {
        guard let menu = await sidebarMenu(title, containing: "移除固定项", in: window),
            let item = menu.item(withTitle: "移除固定项"), menu.item(withTitle: "重新打开") != nil,
            menu.item(withTitle: "关闭页面") == nil, menu.item(withTitle: "取消固定并移到 Today") != nil
        else { return false }
        menu.performActionForItem(at: menu.index(of: item))
        return await IntegrationRunner.waitFor { buttonEnabled("撤销移除固定项", in: window) == true }
    }

    static func performCommandKey(_ key: String, modifiers: NSEvent.ModifierFlags = .command) -> Bool {
        // Let the keyboard layout translate both character fields, including Command-Shift shortcuts.
        let physical = (0..<128).lazy.compactMap { code in
            CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(code), keyDown: true)
        }.first { event in
            event.flags = []
            return NSEvent(cgEvent: event)?.charactersIgnoringModifiers?.lowercased() == key.lowercased()
        }
        guard !key.isEmpty, let physical else { return false }
        physical.flags = CGEventFlags(rawValue: UInt64(modifiers.rawValue))
        guard let event = NSEvent(cgEvent: physical) else { return false }
        return NSApp.mainMenu?.performKeyEquivalent(with: event) == true
    }

    private static func choose(
        _ title: String, from pickerTitle: String, in sheet: NSWindow, selected: (() -> Bool)? = nil
    ) async -> Bool {
        func popup() -> NSAccessibilityProtocol? {
            (control(pickerTitle, role: .popUpButton, in: sheet) ?? control(
                pickerTitle, role: .menuButton, in: sheet)
                ?? control(pickerTitle, role: .button, in: sheet)) as? NSAccessibilityProtocol
        }
        guard await IntegrationRunner.waitFor({ popup()?.isAccessibilityEnabled() == true }),
            let picker = popup()
        else { return false }
        let observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main
        ) { note in
            guard let menu = note.object as? NSMenu else { return }
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                let index = menu.indexOfItem(withTitle: title)
                if index >= 0 { menu.performActionForItem(at: index) }
                menu.cancelTrackingWithoutAnimation()
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        sheet.makeKeyAndOrderFront(nil)
        _ = picker.accessibilityPerformPress()
        return await IntegrationRunner.waitFor {
            if let selected { return selected() }
            let current = control(pickerTitle, role: .popUpButton, in: sheet) as? NSAccessibilityProtocol
            return current?.accessibilityValue() as? String == title
        }
    }

    private static func iconSheet(with title: String, for tabID: UUID, store: BrowserStore, window: NSWindow)
        async -> NSWindow?
    {
        guard store.perform(.changeTabIcon, target: tabID), store.iconPicker?.id == .tab(tabID),
            await IntegrationRunner.waitFor({
                window.attachedSheet.flatMap { control(title, role: .button, in: $0) } != nil
            })
        else { return nil }
        return window.attachedSheet
    }

    private static func chooseIcon(
        _ title: String, for tabID: UUID, store: BrowserStore, window: NSWindow, cancel: Bool = false
    )
        async -> Bool
    {
        guard let sheet = await iconSheet(with: title, for: tabID, store: store, window: window)
        else { return false }
        let original = store.tab(tabID)?.arcIcon
        _ = control(title, role: .button, in: sheet)?.accessibilityPerformPress?()
        guard await IntegrationRunner.waitFor({ buttonEnabled("应用", in: sheet) == true }),
            store.tab(tabID)?.arcIcon == original, window.attachedSheet === sheet
        else { return false }
        _ = control(cancel ? "取消" : "应用", role: .button, in: sheet)?.accessibilityPerformPress?()
        return await IntegrationRunner.waitFor { window.attachedSheet == nil && store.iconPicker == nil }
    }

    private static func cancelImageFilePicker(for tabID: UUID, store: BrowserStore, window: NSWindow) async
        -> Bool
    {
        let title = "选择图片…"
        guard let sheet = await iconSheet(with: title, for: tabID, store: store, window: window)
        else { return false }
        _ = control(title, role: .button, in: sheet)?.accessibilityPerformPress?()
        func openPanel() -> NSOpenPanel? {
            NSApp.windows.compactMap { $0 as? NSOpenPanel }.first(where: \.isVisible)
        }
        let appeared = await IntegrationRunner.waitFor { openPanel() != nil }
        openPanel()?.cancel(nil)
        let returned = await IntegrationRunner.waitFor {
            openPanel() == nil && window.attachedSheet === sheet && buttonEnabled("选择图片…", in: sheet) == true
        }
        _ = control("取消", role: .button, in: sheet)?.accessibilityPerformPress?()
        let closed = await IntegrationRunner.waitFor { window.attachedSheet == nil }
        return appeared && returned && closed
    }

    private static func checkImageIcon(for id: UUID, store: BrowserStore) async throws
        -> [ArcVerificationCheck]
    {
        let file = store.repository.file.deletingLastPathComponent().appendingPathComponent(
            "icon-fixture.tiff")
        let fixture = HStack(spacing: 0) {
            Color.red
            Color.clear
        }.frame(width: 320, height: 160)
        guard let data = ImageRenderer(content: fixture).nsImage?.tiffRepresentation
        else { throw StateError.invalid("Could not create image icon fixture") }
        try data.write(to: file)
        let icon = try await IconImage.importing(file)
        try FileManager.default.removeItem(at: file)
        let folder = TabFolder(spaceID: store.state.currentSpaceID, title: "Icon fixture")
        store.change { state in
            state.folders.append(folder)
            state.setIcon(icon, for: .folder(folder.id))
            state.setIcon(icon, for: .space(folder.spaceID))
            state.setIcon(icon, for: .tab(id))
        }
        guard await store.saveNow(), let saved = try store.repository.load() else {
            throw StateError.invalid("Could not reload image icon fixture")
        }
        let loaded = saved.tab(id)?.arcIcon
        let rendered = ImageRenderer(content: NativeArcIcon(raw: loaded, fallback: "globe", imageSize: 32))
        guard let pixels = rendered.cgImage.map({ NSBitmapImageRep(cgImage: $0) }) else {
            throw StateError.invalid("Could not render the saved icon")
        }
        try Data("invalid image".utf8).write(to: file)
        let invalid = try? await IconImage.importing(file)
        return [
            .init(
                name:
                    "Imported image survives file removal and disk reload for favorites, folders and spaces",
                passed: loaded == icon && saved.currentSpace.arcIcon == icon
                    && saved.folders.first(where: { $0.id == folder.id })?.arcIcon == icon),
            .init(
                name: "Custom icon renders the thumbnail in color with its aspect ratio and transparency",
                passed: IconImage.custom(loaded)?.size == NSSize(width: 128, height: 64)
                    && (pixels.colorAt(x: 4, y: 16)?.usingColorSpace(.sRGB)?.redComponent ?? 0) > 0.9
                    && pixels.colorAt(x: 28, y: 16)?.alphaComponent == 0
                    && pixels.colorAt(x: 4, y: 2)?.alphaComponent == 0),
            .init(name: "Unreadable image data cannot become a sidebar icon", passed: invalid == nil),
        ]
    }

    /// Press a choice in an icon sheet that is already open, then apply it.
    private static func applyIcon(
        _ title: String, for tabID: UUID, store: BrowserStore, sheet: NSWindow, window: NSWindow
    )
        async -> Bool
    {
        let original = store.tab(tabID)?.arcIcon
        _ = control(title, role: .button, in: sheet)?.accessibilityPerformPress?()
        guard await IntegrationRunner.waitFor({ buttonEnabled("应用", in: sheet) == true }),
            store.tab(tabID)?.arcIcon == original, window.attachedSheet === sheet
        else { return false }
        _ = control("应用", role: .button, in: sheet)?.accessibilityPerformPress?()
        return await IntegrationRunner.waitFor { window.attachedSheet == nil && store.iconPicker == nil }
    }

    /// Type a color into the sheet's own field and apply the tile it resolves to. The trace names
    /// the step that did not happen, so a failure can be read from the report.
    private static func typeIcon(
        _ text: String, for tabID: UUID, store: BrowserStore, window: NSWindow
    )
        async -> (applied: Bool, trace: String)
    {
        let field = "图标名称或色值"
        guard store.perform(.changeTabIcon, target: tabID), store.iconPicker?.id == .tab(tabID) else {
            return (false, "command did not open the picker")
        }
        let shown = await IntegrationRunner.waitFor({
            window.attachedSheet.flatMap {
                control(field, role: .textField, in: $0, identifier: InterfaceID.sidebarIconInput)
            } != nil
        })
        guard shown, let sheet = window.attachedSheet,
            let input = control(field, role: .textField, in: sheet, identifier: InterfaceID.sidebarIconInput)
        else { return (false, "sheet=\(window.attachedSheet != nil) field=\(shown)") }
        let original = store.tab(tabID)?.arcIcon
        let typed = await enterText(text, field: input, in: sheet)
        let enabled = await IntegrationRunner.waitFor({ buttonEnabled("应用", in: sheet) == true })
        guard typed, enabled else {
            let value = input.accessibilityValue?() ?? ""
            _ = control("取消", role: .button, in: sheet)?.accessibilityPerformPress?()
            _ = await IntegrationRunner.waitFor { window.attachedSheet == nil && store.iconPicker == nil }
            return (false, "typed=\(typed) applyEnabled=\(enabled) value=\(value)")
        }
        _ = control("应用", role: .button, in: sheet)?.accessibilityPerformPress?()
        let closed = await IntegrationRunner.waitFor { window.attachedSheet == nil && store.iconPicker == nil }
        return (
            closed && store.tab(tabID)?.arcIcon != original,
            "closed=\(closed) icon=\(String(describing: store.tab(tabID)?.arcIcon))"
        )
    }

    /// Flat tiles go in through the same sheet and the same field, then come back as pixels.
    private static func checkSolidIcon(for id: UUID, store: BrowserStore, window: NSWindow) async throws
        -> [ArcVerificationCheck]
    {
        let spaceID = store.state.currentSpaceID
        let spaceIcon = store.state.currentSpace.arcIcon
        let circle = SolidIcon.icon("00C7BE", shape: SolidIcon.circle)
        let folder = TabFolder(spaceID: spaceID, title: "Solid icon fixture")
        defer {
            store.change { state in
                state.folders.removeAll { $0.id == folder.id }
                state.setIcon(spaceIcon, for: .space(spaceID))
            }
        }
        store.change { state in
            state.folders.append(folder)
            state.setIcon(circle, for: .folder(folder.id))
            state.setIcon(circle, for: .space(spaceID))
        }
        guard await store.saveNow(), let saved = try store.repository.load() else {
            throw StateError.invalid("Could not reload the solid icon fixture")
        }
        func pixel(_ icon: JSONValue?, size: Int, _ x: Int, _ y: Int) -> NSColor? {
            let rendered = ImageRenderer(content: NativeArcIcon(raw: icon, fallback: "globe", imageSize: CGFloat(size)))
            return rendered.cgImage.map { NSBitmapImageRep(cgImage: $0) }?.colorAt(x: x, y: y)?
                .usingColorSpace(.sRGB)
        }
        // The same renderer paints a plain swatch of the hex, so the comparison does not depend on
        // how the test display's color space tags the bitmap.
        func reference(_ hex: String) -> NSColor? {
            let rendered = ImageRenderer(content: Color(hex: hex).frame(width: 8, height: 8))
            return rendered.cgImage.map { NSBitmapImageRep(cgImage: $0) }?.colorAt(x: 4, y: 4)?
                .usingColorSpace(.sRGB)
        }
        func text(_ color: NSColor?) -> String {
            guard let color else { return "nil" }
            return String(
                format: "%.3f,%.3f,%.3f a%.2f", color.redComponent, color.greenComponent, color.blueComponent,
                color.alphaComponent)
        }
        func matches(_ icon: JSONValue?, _ hex: String, size: Int = 32) -> Bool {
            guard let color = pixel(icon, size: size, size / 2, size / 2), let expected = reference(hex) else {
                return false
            }
            return abs(color.redComponent - expected.redComponent) < 0.01
                && abs(color.greenComponent - expected.greenComponent) < 0.01
                && abs(color.blueComponent - expected.blueComponent) < 0.01 && color.alphaComponent > 0.99
        }
        func clears(_ icon: JSONValue?) -> Bool { pixel(icon, size: 32, 1, 1)?.alphaComponent == 0 }
        let square = SolidIcon.icon("FF3B30")
        let paint: [String: String] = [
            "circle32": text(pixel(circle, size: 32, 16, 16)), "circle15": text(pixel(circle, size: 15, 7, 7)),
            "square16": text(pixel(square, size: 16, 8, 8)), "circleCorner": text(pixel(circle, size: 32, 1, 1)),
            "squareCorner": text(pixel(square, size: 32, 1, 1)), "referenceMint": text(reference("00C7BE")),
            "referenceRed": text(reference("FF3B30")),
        ]
        // Open the sheet twice: once to switch to circles and pick the mint one, once for the color
        // well. A sheet left open blocks what follows.
        var idle = false, rounded = false, picked = false
        func openSheet() async -> NSWindow? {
            guard store.perform(.changeTabIcon, target: id), store.iconPicker?.id == .tab(id),
                await IntegrationRunner.waitFor({
                    guard let sheet = window.attachedSheet else { return false }
                    return buttonEnabled(
                        "薄荷", identifier: InterfaceID.sidebarIconSwatch("00C7BE"), in: sheet) == true
                })
            else { return nil }
            return window.attachedSheet
        }
        func closeSheet(_ sheet: NSWindow) async {
            guard window.attachedSheet === sheet else { return }
            _ = control("取消", role: .button, in: sheet)?.accessibilityPerformPress?()
            _ = await IntegrationRunner.waitFor { window.attachedSheet == nil && store.iconPicker == nil }
        }
        if let sheet = await openSheet() {
            // The color well reports its starting color when it appears. That must not become a draft.
            try? await Task.sleep(for: .milliseconds(400))
            idle = buttonEnabled("应用", in: sheet) == false
            for role in [NSAccessibility.Role.radioButton, .button] {
                if let segment = control("圆形", role: role, in: sheet) {
                    _ = segment.accessibilityPerformPress?()
                    break
                }
            }
            let mint = InterfaceID.sidebarIconSwatch("00C7BE")
            if await IntegrationRunner.waitFor({
                control("薄荷", role: .button, in: sheet, identifier: mint)?.accessibilityLabel?() == "薄荷圆形"
            }) {
                rounded = await applyIcon("薄荷圆形", for: id, store: store, sheet: sheet, window: window)
                    && store.tab(id)?.arcIcon == circle
            }
            await closeSheet(sheet)
        }
        var wellTrace = "well missing", wellRole = "none"
        if let sheet = await openSheet() {
            wellTrace = ""
            let well = control("自定义颜色", role: .colorWell, in: sheet, identifier: InterfaceID.sidebarIconColorWell)
            wellRole = well?.accessibilityRole?()?.rawValue ?? "none"
            _ = well?.accessibilityPerformPress?()
            let shown = await IntegrationRunner.waitFor({ NSColorPanel.shared.isVisible })
            wellTrace += " panel=\(shown)"
            if shown {
                NSColorPanel.shared.color = NSColor(srgbRed: 26 / 255, green: 51 / 255, blue: 77 / 255, alpha: 1)
                let enabled = await IntegrationRunner.waitFor({ buttonEnabled("应用", in: sheet) == true })
                wellTrace += " applyEnabled=\(enabled)"
                if enabled {
                    _ = control("应用", role: .button, in: sheet)?.accessibilityPerformPress?()
                    let closed = await IntegrationRunner.waitFor({ window.attachedSheet == nil && store.iconPicker == nil })
                    wellTrace += " closed=\(closed) icon=\(String(describing: store.tab(id)?.arcIcon))"
                    picked = closed && store.tab(id)?.arcIcon == SolidIcon.icon("1A334D", shape: SolidIcon.circle)
                }
            }
            NSColorPanel.shared.close()
            await closeSheet(sheet)
        }
        return [
            .init(name: "Opening the icon sheet leaves the saved icon untouched until a choice is made", passed: idle),
            .init(
                name: "The color well applies the picked color as a flat tile", passed: picked,
                expected: "#1A334D circle", observed: "well=\(wellRole) \(wellTrace)"),
            .init(
                name: "Solid tiles survive save and disk reload for folders and spaces",
                passed: saved.folders.first(where: { $0.id == folder.id })?.arcIcon == circle
                    && saved.currentSpace.arcIcon == circle),
            .init(
                name: "Switching the icon sheet to circles applies the chosen circle to the tab",
                passed: rounded),
            .init(
                name: "A solid icon paints its own color as a square or a circle and leaves the corner clear",
                passed: matches(circle, "00C7BE") && matches(circle, "00C7BE", size: 15)
                    && matches(square, "FF3B30", size: 16) && clears(circle) && clears(square),
                expected: "center equals a plain swatch of the same color, corner alpha 0",
                observed: paint.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")),
            .init(
                name: "An unknown shape draws the square and a field without a color is not a solid icon",
                passed: matches(.object(["color": .string("#FFFFFF"), "shape": .string("hexagon")]), "FFFFFF")
                    && SolidIcon.color(in: .object(["color": .string("not a color")])) == nil
                    && SolidIcon.color(in: .object(["symbol": .string("star")])) == nil),
        ]
    }

    @available(macOS 15.4, *)
    private static func checkPasswordExtension(at url: URL) async throws -> [ArcVerificationCheck] {
        // Pin this regression fixture to Apple's 3.4.0 XPI and the digest published by Mozilla.
        let attributes = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard attributes.isRegularFile == true, attributes.fileSize == 882_366 else {
            throw StateError.invalid("Expected the official iCloud Passwords 3.4.0 Firefox package")
        }
        let data = try Data(contentsOf: url)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == "0cffb1716a9eff72e44a592bdef05e32d102d68253fdc508e5e6bdb5880ecbef" else {
            throw StateError.invalid("The iCloud Passwords fixture differs from Mozilla's published package")
        }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: directory) }
        let archive = directory.appendingPathComponent("icloud-passwords.xpi")
        try data.write(to: archive)

        let configuration = WKWebExtensionController.Configuration.nonPersistent()
        configuration.defaultWebsiteDataStore = .nonPersistent()
        let controller = WKWebExtensionController(configuration: configuration)
        let package = try await WKWebExtension(resourceBaseURL: archive)
        let context = WKWebExtensionContext(for: package)
        // No site permissions, real tabs or native messaging delegate in this compatibility check.
        context.setPermissionStatus(.grantedExplicitly, for: .webNavigation)
        try controller.load(context)
        defer { try? controller.unload(context) }
        try await context.loadBackgroundContent()
        guard let popup = context.action(for: nil)?.popupWebView,
            await IntegrationRunner.waitFor({
                popup.url?.scheme == context.baseURL.scheme && popup.url?.host == context.baseURL.host
                    && !popup.isLoading
            })
        else { throw StateError.invalid("The iCloud Passwords extension popup did not load") }
        let capabilities =
            try await popup.evaluateJavaScript(
                """
                (() => {
                  const navigation = globalThis.chrome?.webNavigation;
                  return {
                    loaded: document.readyState === "complete",
                    onCompleted: typeof navigation?.onCompleted?.addListener === "function",
                    onTabReplaced: typeof navigation?.onTabReplaced?.addListener === "function"
                  };
                })()
                """
            ) as? [String: Bool]
        return [
            .init(
                name: "Official iCloud Passwords background and popup document load in isolated WebKit",
                passed: package.requestedPermissions.contains(.nativeMessaging) && context.errors.isEmpty
                    && capabilities?["loaded"] == true),
            .init(
                name: "The extension can observe completed navigation with its requested permission",
                passed: capabilities?["onCompleted"] == true),
            .init(
                name: "WebKit supplies webNavigation.onTabReplaced used by iCloud Passwords 3.4.0",
                passed: capabilities?["onTabReplaced"] == true),
        ]
    }

    // Keep temporary strong ARC lifetimes outside the long-running async check frame.
    private static func closedLittleProbe(store: BrowserStore, delegate: AppDelegate) -> (
        WeakObject<NSWindow>, WeakObject<BrowserSession>
    ) {
        autoreleasepool {
            let window = delegate.littleWindows.open(store: store)
            let controller = delegate.littleWindows.controller(for: window)!
            let references = (WeakObject(window), WeakObject(controller))
            (controller as! WebController).web.load(URLRequest(url: URL(string: "about:blank")!))
            window.close()
            return references
        }
    }
    /// Long pinned lists stand in for a restarted window: the scroll view is destroyed and
    /// created again, the same way a new process builds the sidebar. Offsets live only in that view.
    private static func checkSidebarRestingScroll(
        store: BrowserStore, window: NSWindow, spaceA: UUID, profileA: UUID, spaceB: UUID,
        profileB: UUID, check: (String, Bool) -> Void
    ) async {
        let topA = "Sidebar top fixture"
        let topB = "Other sidebar top fixture"
        let bottom = "新标签页"
        var ids: [UUID] = []
        store.change { state in
            for i in 0..<40 {
                var tab = BrowserTab(
                    spaceID: spaceA, profileID: profileA,
                    title: i == 0 ? topA : "Sidebar filler \(i)", url: "about:blank", location: .pinned)
                tab.sortIndex = i
                ids.append(tab.id)
                state.tabs.append(tab)
                var other = BrowserTab(
                    spaceID: spaceB, profileID: profileB,
                    title: i == 0 ? topB : "Other sidebar filler \(i)", url: "about:blank",
                    location: .pinned)
                other.sortIndex = i
                ids.append(other.id)
                state.tabs.append(other)
            }
        }
        defer {
            store.change { state in
                for id in ids { state.remove(id) }
                if state.currentSpaceID != spaceA { state.switchSpace(spaceA) }
            }
        }
        guard await recreateSidebar(store: store, window: window) else {
            check("A recreated sidebar opens with its scrollbar at the bottom", false)
            check("A scrollbar moved during this launch stays where it was put", false)
            check("A space visited for the first time also opens at the bottom", false)
            check("Returning to a space keeps the scroll position chosen in this launch", false)
            check("Restarting the sidebar forgets the in-session scroll position", false)
            return
        }
        let openedAtBottom = await IntegrationRunner.waitFor {
            guard let scroll = sidebarScroll(in: window) else { return false }
            return scrollIsAtBottom(scroll) && hittable(bottom, in: window) && !hittable(topA, in: window)
        }
        var bottomHeld = false
        if openedAtBottom {
            bottomHeld = await holds {
                guard let scroll = sidebarScroll(in: window) else { return false }
                return scrollIsAtBottom(scroll)
            }
        }
        if !bottomHeld {
            print(
                "Sidebar bottom diagnostic:", describeScroll(sidebarScroll(in: window)),
                "top", hittable(topA, in: window), "bottom", hittable(bottom, in: window))
        }
        check("A recreated sidebar opens with its scrollbar at the bottom", bottomHeld)
        if let scroll = sidebarScroll(in: window) { scrollToFraction(scroll, 0.5) }
        let reachedMiddle = await IntegrationRunner.waitFor {
            guard let scroll = sidebarScroll(in: window) else { return false }
            return scrollIsInMiddle(scroll) && !hittable(topA, in: window) && !hittable(bottom, in: window)
        }
        var heldMiddle = false
        if reachedMiddle {
            heldMiddle = await holds {
                guard let scroll = sidebarScroll(in: window) else { return false }
                return scrollIsInMiddle(scroll) && !hittable(topA, in: window)
                    && !hittable(bottom, in: window)
            }
        }
        check("A scrollbar moved during this launch stays where it was put", heldMiddle)
        store.change { $0.switchSpace(spaceB) }
        let otherAtBottom = await IntegrationRunner.waitFor {
            guard let scroll = sidebarScroll(in: window), store.state.currentSpaceID == spaceB
            else { return false }
            return scrollIsAtBottom(scroll) && hittable(bottom, in: window) && !hittable(topB, in: window)
        }
        if !otherAtBottom {
            print(
                "Sidebar space diagnostic:", describeScroll(sidebarScroll(in: window)),
                "topB", hittable(topB, in: window), "bottom", hittable(bottom, in: window),
                "onB", store.state.currentSpaceID == spaceB)
        }
        check("A space visited for the first time also opens at the bottom", otherAtBottom)
        store.change { $0.switchSpace(spaceA) }
        let restored = await IntegrationRunner.waitFor {
            guard let scroll = sidebarScroll(in: window), store.state.currentSpaceID == spaceA
            else { return false }
            return scrollIsInMiddle(scroll) && !hittable(topA, in: window) && !hittable(bottom, in: window)
        }
        if !restored {
            print("Sidebar restore diagnostic:", describeScroll(sidebarScroll(in: window)))
        }
        check("Returning to a space keeps the scroll position chosen in this launch", restored)
        guard await recreateSidebar(store: store, window: window) else {
            check("Restarting the sidebar forgets the in-session scroll position", false)
            return
        }
        let restarted = await IntegrationRunner.waitFor {
            guard let scroll = sidebarScroll(in: window), store.state.currentSpaceID == spaceA
            else { return false }
            return scrollIsAtBottom(scroll) && hittable(bottom, in: window) && !hittable(topA, in: window)
        }
        check("Restarting the sidebar forgets the in-session scroll position", restarted)
    }

    private static func recreateSidebar(store: BrowserStore, window: NSWindow) async
        -> Bool
    {
        guard store.state.sidebarVisible, store.perform(.toggleSidebar) else { return false }
        // Yield so SwiftUI actually drops the sidebar. Two toggles in one turn cancel out.
        try? await Task.sleep(nanoseconds: 50_000_000)
        guard
            await IntegrationRunner.waitFor({
                !store.state.sidebarVisible && sidebarScroll(in: window) == nil
            })
        else { return false }
        guard store.perform(.toggleSidebar) else { return false }
        return await IntegrationRunner.waitFor({
            store.state.sidebarVisible && sidebarScroll(in: window) != nil
        })
    }

    private static func checkSpaceBar(
        store: BrowserStore, window: NSWindow, output: URL, record: (ArcVerificationCheck) -> Void
    ) async throws {
        let workspace = NSHostingView(rootView: WorkspaceView(store: store))
        workspace.sizingOptions = []
        window.contentView = workspace
        let width = workspace.bounds.width
        let preferred = ReplicaTheme.sidebarDefault
        guard let other = store.state.spaces.first(where: { $0.id != store.state.currentSpaceID }) else {
            throw StateError.invalid("Missing second Space")
        }
        // The hidden host exposes no SwiftUI buttons via AX. Read each glyph along its midline.
        let bar = window.convertToScreen(NSRect(x: 0, y: 0, width: width, height: SpaceBar.height))
        func positions() -> [Int] {
            workspace.layoutSubtreeIfNeeded()
            guard let band = strip(ofRow: bar, from: bar.minX, width: width, in: window),
                let background = pixel(band, column: 0) else { return [] }
            var starts: [Int] = []
            var previous = -10
            for x in 0..<Int(width) {
                guard let color = pixel(band, column: x * band.pixelsWide / Int(width)),
                    max(abs(color.r - background.r), abs(color.g - background.g)) > 0.07 else { continue }
                if x - previous > 8 { starts.append(x) }
                previous = x
            }
            return starts
        }
        func settled(_ expected: CGFloat) async -> Bool {
            await IntegrationRunner.waitFor {
                workspace.layoutSubtreeIfNeeded()
                guard let edge = dividerEdge(in: window) else { return false }
                return abs(edge - expected) < 1 && positions().count == 4
            }
        }
        let ready = await settled(NSWorkspace.shared.isVoiceOverEnabled ? preferred : preferred / 2)
        let initial = positions()
        let centered = initial.count == 4 && initial[1] < Int(width / 2) && initial[2] > Int(width / 2)
            && abs(initial[0] + initial[3] - Int(width)) < 16
        var layout = ArcVerificationCheck(name: "Space controls sit at the bottom center of the window",
            passed: ready && centered, observed: String(describing: initial))
        if let bitmap = workspace.bitmapImageRepForCachingDisplay(in: workspace.bounds) {
            workspace.cacheDisplay(in: workspace.bounds, to: bitmap)
            if let png = bitmap.representation(using: .png, properties: [:]) {
                try png.write(to: output.deletingLastPathComponent().appendingPathComponent("workspace.png"))
                layout.artifacts = ["workspace.png"]
            }
        }
        record(layout)
        // Keyboard search uses the same expanded width as pointer dwell without moving the cursor.
        store.typeTravelQuery = "a"
        let expanded = await settled(preferred)
        record(.init(name: "Expanding the sidebar keeps every Space control in place",
            passed: expanded && centered && positions() == initial))
        store.clearTypeTravel()
        _ = store.perform(.toggleSidebar)
        let hidden = await IntegrationRunner.waitFor {
            workspace.layoutSubtreeIfNeeded()
            return dividerEdge(in: window) == nil
        }
        let stable = hidden && centered && positions() == initial
        let marker = SolidIcon.icon("FF3B30")
        store.change { $0.setIcon(marker, for: .space(other.id)) }
        store.switchSpace(other.id)
        let switched = await IntegrationRunner.waitFor {
            workspace.layoutSubtreeIfNeeded()
            return hasRed(in: strip(ofRow: bar, from: bar.midX, width: 40, in: window))
        }
        record(.init(name: "The same bar updates when switching Spaces with the sidebar hidden",
            passed: stable && switched && store.state.currentSpaceID == other.id && !store.state.sidebarVisible))

        store.change { state in
            for i in 1...40 { state.addSpace(title: "Space \(i)") }
            state.setIcon(marker, for: .space(state.currentSpaceID))
        }
        let visible = await IntegrationRunner.waitFor {
            let row = positions()
            guard let left = row.first, let right = row.last, left < 40, right > Int(width) - 40 else {
                return false
            }
            return hasRed(in: strip(ofRow: bar, from: bar.maxX - 80, width: 38, in: window))
        }
        record(.init(name: "An overflowing strip reveals its last Space between the two fixed buttons",
            passed: visible && !window.isVisible, observed: String(describing: positions())))
    }

    /// The resting sidebar uses half of the preferred width. Moving the real pointer into and out of
    /// the navigation strip checks the transition without overwriting the saved width preference.
    private static func checkSidebarHoverWidth(
        store: BrowserStore, window: NSWindow, output: URL, record: (ArcVerificationCheck) -> Void
    ) async {
        func check(_ name: String, _ passed: Bool) {
            record(.init(name: name, passed: passed))
        }
        let originalPreference = store.state.sidebarWidth
        let previousTab = store.selectedTab?.id
        defer { store.change { $0.sidebarWidth = originalPreference } }
        let fixtureSpace = store.state.currentSpaceID
        let fixtureProfile = store.state.currentSpace.profileID
        let fixtureFolder = TabFolder(spaceID: fixtureSpace, title: "悬停宽度项目文件夹")
        let fixtureFavorite = BrowserTab(
            spaceID: fixtureSpace, profileID: fixtureProfile, title: "设计评审画板",
            url: "https://favorite.example.test/", location: .favorite)
        let fixturePinned = BrowserTab(
            spaceID: fixtureSpace, profileID: fixtureProfile, title: "任务中心管理系统",
            url: "about:blank", location: .pinned)
        var fixtureNested = BrowserTab(
            spaceID: fixtureSpace, profileID: fixtureProfile, title: "字典配置与项目权限管理系统",
            url: "https://nested.example.test/", location: .pinned, folderID: fixtureFolder.id)
        fixtureNested.sortIndex = 2
        let fixtureToday = BrowserTab(
            spaceID: fixtureSpace, profileID: fixtureProfile, title: "AppKit Tracking Area 指南",
            url: "https://today.example.test/")
        let fixtureTabs = [fixtureFavorite, fixturePinned, fixtureNested, fixtureToday]
        store.change { state in
            state.folders.append(fixtureFolder)
            state.tabs.append(contentsOf: fixtureTabs)
        }
        defer {
            store.change { state in
                for tab in fixtureTabs { state.remove(tab.id) }
                state.folders.removeAll { $0.id == fixtureFolder.id }
                if let previousTab { state.select(previousTab) }
            }
        }
        guard let content = window.contentView else {
            check("A resting sidebar settles at half width without changing its saved preference", false)
            check("Entering the sidebar restores its preferred width", false)
            check("Leaving the sidebar returns it to half width after a short pause", false)
            check("Dense sidebar controls simplify at half width and return while hovering", false)
            check("Keyboard search keeps the sidebar readable while typing", false)
            return
        }
        let windowWidth = content.bounds.width
        let preferred = ReplicaTheme.clampedSidebarWidth(
            CGFloat(originalPreference ?? Double(ReplicaTheme.sidebarDefault)), windowWidth: windowWidth)
        let compact = preferred / 2
        let voiceOver = NSWorkspace.shared.isVoiceOverEnabled
        let resting = voiceOver ? preferred : compact
        func sectionActionsVisible() -> Bool {
            control("整理", role: .button, in: window) != nil
                && control("清空", role: .button, in: window) != nil
        }
        func rowCloseVisible() -> Bool {
            control("归档标签：\(fixtureToday.title)", role: .button, in: window) != nil
        }
        func controlsSimplified() -> Bool {
            voiceOver || (!sectionActionsVisible() && !rowCloseVisible())
        }
        func denseControlsVisible() -> Bool { sectionActionsVisible() && rowCloseVisible() }
        func edgeIs(_ width: CGFloat) -> Bool {
            guard let edge = dividerEdge(in: window) else { return false }
            return abs(edge - width) < 4
        }
        func preferenceUnchanged() -> Bool { store.state.sidebarWidth == originalPreference }
        func captureStrip(_ filename: String) -> String? {
            let width = min(content.bounds.width, preferred + ReplicaTheme.paneDividerThickness + 24)
            let rect = NSRect(x: 0, y: 0, width: width, height: content.bounds.height)
            guard let image = content.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
            content.cacheDisplay(in: rect, to: image)
            guard let png = image.representation(using: .png, properties: [:]) else { return nil }
            do {
                try png.write(to: output.deletingLastPathComponent().appendingPathComponent(filename))
                return filename
            } catch { return nil }
        }
        var shots: [String] = []
        let headerY = content.bounds.height - 70
        let outside = NSPoint(x: min(windowWidth - 24, preferred + 180), y: headerY)
        guard let firstMove = warpPointer(to: outside, in: window, requiringFocus: false) else {
            check("A resting sidebar settles at half width without changing its saved preference", false)
            check("Entering the sidebar restores its preferred width", false)
            check("Leaving the sidebar returns it to half width after a short pause", false)
            check("Dense sidebar controls simplify at half width and return while hovering", false)
            check("Keyboard search keeps the sidebar readable while typing", false)
            return
        }
        var lastTarget = firstMove.target
        let originalPointer = firstMove.original
        defer { restorePointer(originalPointer, ifStillAt: lastTarget) }

        let settled = await IntegrationRunner.waitFor { edgeIs(resting) }
        let compactSimplified = await IntegrationRunner.waitFor { controlsSimplified() }
        if let shot = captureStrip("sidebar-hover-compact.png") { shots.append(shot) }
        let settledPreference = preferenceUnchanged()
        if !settled || !settledPreference {
            print(
                "Sidebar hover settle:", dividerEdge(in: window) as Any, "target", compact,
                "preference", store.state.sidebarWidth as Any, "original", originalPreference as Any)
        }
        check(
            "A resting sidebar settles at half width without changing its saved preference",
            settled && settledPreference)

        let inside = NSPoint(x: max(18, compact / 2), y: headerY)
        func movePointer(to point: NSPoint) {
            guard let move = warpPointer(to: point, in: window, requiringFocus: false) else { return }
            lastTarget = move.target
        }
        // Stay outside past the original deadline to catch a late expansion after a brief pass.
        movePointer(to: inside)
        let briefVisit = await holds { edgeIs(resting) }
        movePointer(to: outside)
        let cancelled = await holds({ edgeIs(resting) }, draws: 12)
        check(
            "Passing through the sidebar cancels the pending expansion",
            briefVisit && cancelled && preferenceUnchanged())

        let earliestExpansion = ContinuousClock.now + .milliseconds(600)
        movePointer(to: inside)
        let began = await IntegrationRunner.waitFor { voiceOver || !edgeIs(resting) }
        let waited = voiceOver || (began && ContinuousClock.now >= earliestExpansion)
        check("The sidebar waits for 300 ms of continuous hover before expanding", waited)
        let expanded = await IntegrationRunner.waitFor { edgeIs(preferred) }
        let expandedDense = await IntegrationRunner.waitFor { denseControlsVisible() }
        if let shot = captureStrip("sidebar-hover-expanded.png") { shots.append(shot) }
        let expandedPreference = preferenceUnchanged()
        if !expanded || !expandedPreference {
            print(
                "Sidebar hover expand:", dividerEdge(in: window) as Any, "target", preferred,
                "preference", store.state.sidebarWidth as Any, "original", originalPreference as Any)
        }
        check("Entering the sidebar restores its preferred width", expanded && expandedPreference)

        // Keep the pointer within the resting width, so a geometric exit cannot pass this check.
        if let point = hittableButtonPoint(fixturePinned.title, in: window) {
            let click = NSPoint(x: min(point.x, inside.x), y: point.y)
            movePointer(to: click)
            try? IntegrationRunner.postClick(at: click, in: window)
        }
        let selected = await IntegrationRunner.waitFor { store.selectedTab?.id == fixturePinned.id }
        // The first movement must precede the normal 180 ms exit delay.
        let started = await IntegrationRunner.waitFor(timeout: .milliseconds(150)) {
            voiceOver || (dividerEdge(in: window) ?? preferred) < preferred - 1
        }
        let shrank = await IntegrationRunner.waitFor { edgeIs(resting) }
        movePointer(to: inside)
        let stayedNarrow = await holds({ edgeIs(resting) }, draws: 20)
        check(
            "Selecting a tab immediately returns to resting width while the pointer stays inside",
            expanded && selected && started && shrank && stayedNarrow && preferenceUnchanged())

        movePointer(to: outside)
        let stayedOutside = await holds { edgeIs(resting) }
        movePointer(to: inside)
        let reentered = await IntegrationRunner.waitFor { edgeIs(preferred) }
        check(
            "Re-entering the sidebar after a selection expands it again",
            stayedOutside && reentered && preferenceUnchanged())

        movePointer(to: outside)
        let collapsed = await IntegrationRunner.waitFor { edgeIs(resting) }
        let collapsedSimplified = await IntegrationRunner.waitFor { controlsSimplified() }
        if let shot = captureStrip("sidebar-hover-collapsed.png") { shots.append(shot) }
        let collapsedPreference = preferenceUnchanged()
        if !collapsed || !collapsedPreference {
            print(
                "Sidebar hover collapse:", dividerEdge(in: window) as Any, "target", compact,
                "preference", store.state.sidebarWidth as Any, "original", originalPreference as Any)
        }
        check(
            "Leaving the sidebar returns it to half width after a short pause",
            collapsed && collapsedPreference)
        var dense = ArcVerificationCheck(
            name: "Dense sidebar controls simplify at half width and return while hovering",
            passed: compactSimplified && expandedDense && collapsedSimplified)
        if !shots.isEmpty { dense.artifacts = shots }
        record(dense)

        store.typeTravelQuery = "a"
        let searchExpanded = await IntegrationRunner.waitFor { edgeIs(preferred) }
        store.clearTypeTravel()
        let searchReleased = await IntegrationRunner.waitFor { edgeIs(resting) }
        check(
            "Keyboard search keeps the sidebar readable while typing",
            searchExpanded && searchReleased && preferenceUnchanged())
    }

    /// Parks the live cursor in inert header space while sidebar-specific checks run. Those checks
    /// model a user who is already interacting with the strip, so it stays at its preferred width.
    private static func parkPointerInSidebar(
        in window: NSWindow, width: Double?
    ) async -> (target: CGPoint, original: CGPoint)? {
        guard let content = window.contentView else { return nil }
        let preferred = ReplicaTheme.clampedSidebarWidth(
            CGFloat(width ?? Double(ReplicaTheme.sidebarDefault)), windowWidth: content.bounds.width)
        let point = NSPoint(x: max(18, preferred / 4), y: content.bounds.height - 70)
        guard let move = warpPointer(to: point, in: window, requiringFocus: false) else { return nil }
        _ = await IntegrationRunner.waitFor {
            dividerEdge(in: window).map { abs($0 - preferred) < 4 } == true
        }
        return move
    }

    /// Drags the real sidebar gutter. The model and the divider's window position must move together,
    /// and the footer minimum still wins when the pointer travels past it.
    private static func checkSidebarResize(
        store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async {
        let original = store.state.sidebarWidth
        defer { store.change { $0.sidebarWidth = original } }
        let pointerRestore = await parkPointerInSidebar(in: window, width: original)
        defer {
            if let pointerRestore { restorePointer(pointerRestore.original, ifStillAt: pointerRestore.target) }
        }
        guard let bar = await resizeBar(InterfaceID.sidebarResize, in: window),
            let before = dividerEdge(bar)
        else {
            check("Dragging the sidebar edge resizes it and keeps the page column", false)
            check("Dragging past the sidebar minimum stops at the footer limit", false)
            check("Double-clicking the sidebar edge restores the default width", false)
            return
        }
        let windowWidth = window.contentView?.bounds.width ?? 0
        let base = ReplicaTheme.clampedSidebarWidth(
            CGFloat(original ?? Double(ReplicaTheme.sidebarDefault)), windowWidth: windowWidth)
        let wider = ReplicaTheme.clampedSidebarWidth(base + 80, windowWidth: windowWidth)
        let postedWider = await drag(bar, in: window, by: 80)
        let widened = await IntegrationRunner.waitFor {
            widthMatches(wider, store: store) && edgeMatches(before, delta: wider - base, in: window)
                && contentRoom(in: window) + 1 >= ReplicaTheme.contentMinimumWidth
        }
        if !widened {
            print(
                "Sidebar resize widen:", "posted", postedWider, "model", store.state.sidebarWidth as Any,
                "edge", dividerEdge(in: window) as Any, "room", contentRoom(in: window),
                "hit", hitDescription(bar, in: window))
        }
        check("Dragging the sidebar edge resizes it and keeps the page column", postedWider && widened)

        guard let current = await resizeBar(InterfaceID.sidebarResize, in: window) else {
            check("Dragging past the sidebar minimum stops at the footer limit", false)
            check("Double-clicking the sidebar edge restores the default width", false)
            return
        }
        let narrowed = ReplicaTheme.clampedSidebarWidth(wider - 500, windowWidth: windowWidth)
        let beforeNarrow = dividerEdge(current) ?? before
        let postedNarrow = await drag(current, in: window, by: -500)
        let atFloor = await IntegrationRunner.waitFor {
            widthMatches(narrowed, store: store)
                && edgeMatches(beforeNarrow, delta: narrowed - wider, in: window)
                && abs(narrowed - ReplicaTheme.sidebarMinimum) < 0.5
        }
        if !atFloor {
            print(
                "Sidebar resize floor:", "posted", postedNarrow, "model", store.state.sidebarWidth as Any,
                "edge", dividerEdge(in: window) as Any)
        }
        check("Dragging past the sidebar minimum stops at the footer limit", postedNarrow && atFloor)

        guard let resetTarget = await resizeBar(InterfaceID.sidebarResize, in: window) else {
            check("Double-clicking the sidebar edge restores the default width", false)
            return
        }
        let restored = ReplicaTheme.clampedSidebarWidth(
            ReplicaTheme.sidebarDefault, windowWidth: windowWidth)
        let postedReset = await doubleClick(resetTarget, in: window)
        let reset = await IntegrationRunner.waitFor { widthMatches(restored, store: store) }
        if !reset {
            print(
                "Sidebar resize reset:", "posted", postedReset, "model", store.state.sidebarWidth as Any)
        }
        check("Double-clicking the sidebar edge restores the default width", postedReset && reset)
    }

    private static func widthMatches(_ width: CGFloat, store: BrowserStore) -> Bool {
        guard let stored = store.state.sidebarWidth else { return false }
        return abs(stored - Double(width)) < 1.5
    }

    private static func edgeMatches(_ before: CGFloat, delta: CGFloat, in window: NSWindow) -> Bool {
        guard let edge = dividerEdge(in: window) else { return false }
        return abs(edge - before - delta) < 4
    }

    private static func contentRoom(in window: NSWindow) -> CGFloat {
        guard let divider = view(identifier: InterfaceID.sidebarResize, in: window),
            let content = window.contentView
        else { return 0 }
        return content.bounds.width - divider.convert(divider.bounds, to: content).maxX
    }

    private static func dividerEdge(in window: NSWindow) -> CGFloat? {
        guard let view = view(identifier: InterfaceID.sidebarResize, in: window) else { return nil }
        return dividerEdge(view)
    }

    private static func dividerEdge(_ view: NSView) -> CGFloat? {
        let frame = view.convert(view.bounds, to: nil)
        guard frame.width > 4, frame.height > 40 else { return nil }
        return frame.minX
    }

    private static func resizeBar(_ identifier: String, in window: NSWindow) async -> NSView? {
        guard
            await IntegrationRunner.waitFor({
                view(identifier: identifier, in: window).flatMap { dividerEdge($0) } != nil
            })
        else { return nil }
        return view(identifier: identifier, in: window)
    }

    private static func view(identifier: String, in window: NSWindow) -> NSView? {
        guard let root = window.contentView else { return nil }
        var found: NSView?
        func walk(_ view: NSView) {
            if found != nil { return }
            if view.accessibilityIdentifier() == identifier {
                found = view
                return
            }
            for child in view.subviews { walk(child) }
        }
        walk(root)
        return found
    }

    private static func hitDescription(_ view: NSView, in window: NSWindow) -> String {
        let point = NSPoint(
            x: view.convert(view.bounds, to: nil).midX, y: view.convert(view.bounds, to: nil).midY)
        let hit = window.contentView?.hitTest(point)
        return hit?.accessibilityIdentifier() ?? String(describing: type(of: hit))
    }

    /// Tracking areas consult the live cursor even when the motion event itself is synthesized.
    /// The returned target lets the caller put the user's pointer back only if it did not move on.
    private static func warpPointer(
        to point: NSPoint, in window: NSWindow, requiringFocus: Bool = true
    ) -> (target: CGPoint, original: CGPoint)? {
        guard (!requiringFocus || (window.isKeyWindow && NSApp.isActive)),
            let top = NSScreen.screens.first?.frame.maxY,
            let original = CGEvent(source: nil)?.location
        else { return nil }
        let screen = window.convertPoint(toScreen: point)
        let target = CGPoint(x: screen.x, y: top - screen.y)
        guard CGWarpMouseCursorPosition(target) == .success else { return nil }
        if let event = IntegrationRunner.mouseEvent(.mouseMoved, at: point, in: window) {
            window.sendEvent(event)
        }
        return (target, original)
    }

    private static func restorePointer(_ original: CGPoint, ifStillAt target: CGPoint) {
        guard let now = CGEvent(source: nil)?.location,
            hypot(now.x - target.x, now.y - target.y) < 2
        else { return }
        CGWarpMouseCursorPosition(original)
    }

    private static func drag(_ view: NSView, in window: NSWindow, by dx: CGFloat) async -> Bool {
        let frame = view.convert(view.bounds, to: nil)
        let start = NSPoint(x: frame.midX, y: frame.midY)
        let end = NSPoint(x: start.x + dx, y: start.y)
        guard post(.leftMouseDown, at: start, in: window) else { return false }
        try? await Task.sleep(for: .milliseconds(40))
        guard post(.leftMouseDragged, at: end, in: window) else { return false }
        try? await Task.sleep(for: .milliseconds(40))
        guard post(.leftMouseUp, at: end, in: window) else { return false }
        return true
    }

    private static func doubleClick(_ view: NSView, in window: NSWindow) async -> Bool {
        let frame = view.convert(view.bounds, to: nil)
        let point = NSPoint(x: frame.midX, y: frame.midY)
        guard post(.leftMouseDown, at: point, in: window, clicks: 1),
            post(.leftMouseUp, at: point, in: window, clicks: 1)
        else { return false }
        try? await Task.sleep(for: .milliseconds(30))
        guard post(.leftMouseDown, at: point, in: window, clicks: 2),
            post(.leftMouseUp, at: point, in: window, clicks: 2)
        else { return false }
        return true
    }

    private static func post(
        _ type: NSEvent.EventType, at point: NSPoint, in window: NSWindow, clicks: Int = 1
    ) -> Bool {
        guard let event = IntegrationRunner.mouseEvent(type, at: point, in: window, clickCount: clicks) else {
            return false
        }
        NSApp.postEvent(event, atStart: false)
        return true
    }

    private static func checkMigratedRuntime(
        store: BrowserStore, delegate: AppDelegate, check: (String, Bool) -> Void
    ) async {
        let window = delegate.window!
        let server = GapProbeServer()
        do {
            let port = try server.start()
            let origin = "http://127.0.0.1:\(port)"
            let profile = store.state.currentSpace.profileID
            func setBlocking(_ on: Bool) {
                store.change { state in
                    guard let index = state.profiles.firstIndex(where: { $0.id == profile }) else { return }
                    state.profiles[index].blocksAdsAndTrackers = on
                }
            }
            setBlocking(true)
            guard let webPage = store.makeTransientController(profileID: profile) as? WebController else {
                throw StateError.invalid("Missing WebKit fixture page")
            }
            webPage.renderView.frame = NSRect(x: 0, y: 0, width: 320, height: 240)
            window.contentView?.addSubview(webPage.renderView)
            try await IntegrationRunner.navigation(webPage) {
                webPage.web.load(URLRequest(url: URL(string: origin + "/")!))
            }
            let blocked = await IntegrationRunner.waitFor {
                server.seen("/pixel.gif") && !server.seen("/tracker.gif")
            }
            let image = await snapshot(webPage)
            check(
                "Built-in tracker rules compile and a matching subresource is blocked while the page image loads",
                blocked && !server.seen("/tracker.gif"))
            check(
                "A real page snapshot is not blank",
                image.map(snapshotIsRed) == true)
            try await checkSnapshotEdits(page: webPage, check: check)
            setBlocking(false)
            try await IntegrationRunner.navigation(webPage) {
                webPage.web.load(URLRequest(url: URL(string: origin + "/unblocked")!))
            }
            check("Turning blocking off allows the same tracker image", server.seen("/tracker.gif"))
            webPage.dispose()

            let historyBefore = store.state.history.map(\.url)
            let tabsBefore = store.state.tabs.map(\.id)
            let privateWindow = delegate.littleWindows.open(
                store: store, profileID: profile, privateSession: true)
            defer { if privateWindow.isVisible { privateWindow.close() } }
            guard let privateWeb = delegate.littleWindows.controller(for: privateWindow) as? WebController
            else {
                throw StateError.invalid("Missing private WebKit page")
            }
            let privateURL = origin + "/private.html"
            try await IntegrationRunner.navigation(privateWeb) {
                privateWeb.web.load(URLRequest(url: URL(string: privateURL)!))
            }
            let privateCookie =
                await invokeWebScript(on: privateWeb.web, "return document.cookie", contentWorld: .page)
                as? String
            var savedPrivately = false
            for _ in 0..<20 {
                let pairs = await cookiePairs(privateWeb.web.configuration.websiteDataStore)
                if pairs.contains("secret=yes") {
                    savedPrivately = true
                    break
                }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
            // Same handler the page uses. The private flag returns before a login can be offered.
            privateWeb.web.callAsyncJavaScript(
                """
                window.webkit.messageHandlers.arcCredential.postMessage({
                  origin: location.origin, username: 'private-user', password: 'private-pass'
                });
                """, arguments: [:], in: nil, in: .defaultClient, completionHandler: nil)
            try? await Task.sleep(nanoseconds: 200_000_000)
            let normal = store.makeTransientController(profileID: privateWeb.profileID) as? WebController
            let normalCookies = await cookiePairs(
                normal?.web.configuration.websiteDataStore ?? .default())
            normal?.dispose()
            let leakedLogin = store.pendingCredentialSaves.values.contains {
                $0.login.username == "private-user"
            }
            let leakedHistory = store.state.history.contains { $0.url == privateURL }
            check(
                "A private window keeps its cookie and does not write history or a saved login",
                privateWeb.privateSession
                    && privateWeb.web.configuration.websiteDataStore.isPersistent == false
                    && privateCookie?.contains("secret=yes") == true
                    && savedPrivately
                    && !normalCookies.contains("secret=yes")
                    && !leakedLogin
                    && !leakedHistory
                    && historyBefore == store.state.history.map(\.url))
            do {
                try await checkPrivateChild(
                    opener: privateWeb, windows: delegate.littleWindows,
                    store: store, check: check)
            } catch { check("Private child navigation and download: \(error.localizedDescription)", false) }
            check(
                "Private navigation leaves normal tabs and history intact",
                store.state.tabs.map(\.id) == tabsBefore && store.state.history.map(\.url) == historyBefore)
            privateWindow.close()
            store.change { state in
                guard let index = state.profiles.firstIndex(where: { $0.id == state.currentSpace.profileID })
                else { return }
                state.profiles[index].siteSearches = [
                    SiteSearch(
                        keyword: "wiki", title: "Wiki",
                        urlTemplate: "https://example.test/search?q={searchTerms}")
                ]
            }
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            store.perform(.newTab)
            let editing = await IntegrationRunner.waitFor { paletteEditor(in: window) != nil }
            var entered = false
            var submitted = false
            if let editor = paletteEditor(in: window) {
                editor.insertText("wiki", replacementRange: editor.selectedRange())
                sendKey("\t", code: 48, to: window)
                entered = await IntegrationRunner.waitFor { paletteEditor(in: window)?.string == "wiki " }
                if entered {
                    editor.insertText("arc test", replacementRange: editor.selectedRange())
                    sendKey("\r", code: 36, to: window)
                    submitted = await IntegrationRunner.waitFor {
                        store.palette == nil
                            && store.selectedTab?.url == "https://example.test/search?q=arc%20test"
                    }
                }
            }
            if !submitted {
                let field = firstTextField(in: window.contentView, identifier: "command-palette-query")
                print(
                    "Palette input:", "active", NSApp.isActive, "key", window.isKeyWindow,
                    "sheet", window.attachedSheet != nil, "open", store.palette != nil,
                    "field", field != nil, "responder",
                    window.firstResponder.map { String(describing: type(of: $0)) } ?? "nil",
                    "editing", editing, "entered", entered, "query", field?.stringValue ?? "")
            }
            check("The command field takes focus and Tab completes its site keyword", editing && entered)
            check("Typing terms and pressing Return opens the site-search URL", submitted)
            store.perform(.newTab)
            _ = await IntegrationRunner.waitFor { paletteEditor(in: window) != nil }
            if let editor = paletteEditor(in: window) {
                editor.insertText(
                    "wiki", replacementRange: NSRange(location: 0, length: (editor.string as NSString).length)
                )
            }
            let other = delegate.littleWindows.open(store: store)
            var littleTab = false
            if await IntegrationRunner.waitFor({
                other.isKeyWindow && firstTextField(in: other.contentView) != nil
            }),
                let field = firstTextField(in: other.contentView), other.makeFirstResponder(field),
                let editor = field.currentEditor() as? NSTextView
            {
                editor.insertText("wiki", replacementRange: editor.selectedRange())
                sendKey("\t", code: 48, to: other)
                littleTab =
                    field.stringValue == "wiki" && field.currentEditor() !== editor
                    && firstTextField(in: window.contentView, identifier: "command-palette-query")?
                        .stringValue == "wiki"
            }
            check("A Little window handles its own Tab while the command bar is open", littleTab)
            other.close()
            store.palette = nil
        } catch {
            check("Migrated runtime check exception: \(error.localizedDescription)", false)
        }
        server.stop()
    }

    static func firstTextField(in view: NSView?, identifier: String? = nil) -> NSTextField? {
        firstMatch(in: view) { item in
            guard let field = item as? NSTextField, field.isEditable,
                identifier == nil || field.identifier?.rawValue == identifier
            else { return nil }
            return field
        }
    }

    static func paletteEditor(in window: NSWindow) -> NSTextView? {
        let field = firstTextField(in: window.contentView, identifier: "command-palette-query")
        guard let editor = field?.currentEditor() as? NSTextView,
            window.isKeyWindow, editor === window.firstResponder
        else { return nil }
        return editor
    }

    static func submitPalette(_ text: String, expecting initial: String, in window: NSWindow) async -> Bool {
        guard await IntegrationRunner.waitFor({ paletteEditor(in: window)?.string == initial }),
            let editor = paletteEditor(in: window)
        else { return false }
        editor.insertText(text, replacementRange: editor.selectedRange())
        sendKey("\r", code: 36, to: window)
        return true
    }

    static func sendKey(
        _ text: String, code: UInt16, to window: NSWindow, modifiers: NSEvent.ModifierFlags = [],
        queued: Bool = false, isARepeat: Bool = false, timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) {
        if let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers,
            timestamp: timestamp, windowNumber: window.windowNumber, context: nil,
            characters: text, charactersIgnoringModifiers: text, isARepeat: isARepeat, keyCode: code)
        {
            if queued { NSApp.postEvent(event, atStart: false) } else { NSApp.sendEvent(event) }
        }
    }

    private static func checkPrivateChild(
        opener: WebController, windows: LittleWindowCoordinator,
        store: BrowserStore, check: (String, Bool) -> Void
    ) async throws {
        let original = Set(windows.windows)
        _ = await invokeWebScript(
            on: opener.web, "document.querySelector('#child').click()", contentWorld: .page)
        guard await IntegrationRunner.waitFor({ !Set(windows.windows).subtracting(original).isEmpty }),
            let childWindow = Set(windows.windows).subtracting(original).first,
            let child = windows.controller(for: childWindow) as? WebController
        else { throw StateError.invalid("Private link did not create a child window") }
        defer { childWindow.close() }
        let loaded = await IntegrationRunner.waitFor {
            child.web.url?.path == "/child" && !child.web.isLoading
        }
        let cookie =
            await invokeWebScript(on: child.web, "return document.cookie", contentWorld: .page)
            as? String
        check(
            "Private child navigation inherits the opener's cookie and nonpersistent store",
            loaded && child.privateSession && cookie?.contains("secret=yes") == true
                && child.web.configuration.websiteDataStore === opener.web.configuration.websiteDataStore)
        let before = store.state.downloadRecords
        let coordinator = store.downloadCoordinator
        let destination = store.repository.file.deletingLastPathComponent().appendingPathComponent(
            "private-fixture.bin")
        let previous = coordinator.destinationProvider
        coordinator.destinationProvider = { _, _, resolve in resolve(destination) }
        defer { coordinator.destinationProvider = previous }
        _ = await invokeWebScript(
            on: child.web, "document.querySelector('#download').click()", contentWorld: .page)
        let finished = await IntegrationRunner.waitFor {
            coordinator.activeIDs.isEmpty
                && (try? Data(contentsOf: destination)) == Data("private fixture".utf8)
        }
        let saved = await store.saveNow()
        let disk = try store.repository.load()
        check(
            "A private download saves the selected file without recording its source in the session",
            finished && saved && store.state.downloadRecords == before && disk?.downloadRecords == before)
    }

    private static func checkSnapshotEdits(page: WebController, check: (String, Bool) -> Void) async throws {
        func color(_ image: NSImage?, x: CGFloat, y: CGFloat) -> NSColor? {
            guard let bitmap = image?.cgImage(forProposedRect: nil, context: nil, hints: nil),
                let sample = bitmap.cropping(
                    to: CGRect(
                        x: floor(x * CGFloat(bitmap.width)),
                        y: floor(y * CGFloat(bitmap.height)), width: 1, height: 1))
            else { return nil }
            return NSBitmapImageRep(cgImage: sample).colorAt(x: 0, y: 0)?.usingColorSpace(.sRGB)
        }
        for size in [CGSize(width: 200, height: 400), CGSize(width: 600, height: 200)] {
            page.renderView.frame.size = size
            page.renderView.layoutSubtreeIfNeeded()
            // A suspended page makes the script return immediately. Retry after thaw until
            // two frames have actually been painted at the new size.
            for _ in 0..<6 {
                await page.waitUntilLive()
                let value = await invokeWebScript(
                    on: page.web,
                    "await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))); return true",
                    contentWorld: .page)
                if value as? Bool == true { break }
            }
            guard let image = await snapshot(page) else {
                throw StateError.invalid("Missing colored snapshot")
            }
            let annotation = SnapshotAnnotation(image: image)
            let scale = min(640 / size.width, 400 / size.height)
            let width = size.width * scale
            let height = size.height * scale
            let x = (640 - width) / 2
            let y = (400 - height) / 2
            let selected = CGRect(
                x: x + width * 0.12, y: y + height * 0.12, width: width * 0.16, height: height * 0.16)
            let crop = annotation.cropped(to: selected)
            let center = color(crop, x: 0.5, y: 0.5)
            let stroke = [
                CGPoint(x: selected.minX, y: selected.midY), CGPoint(x: selected.maxX, y: selected.midY),
            ]
            let line = color(annotation.flattened(strokes: [stroke]), x: 0.2, y: 0.2)
            let padding = annotation.cropped(to: CGRect(x: 0, y: 0, width: 15, height: 15))
            check(
                "Preview selection exports the blue source pixels at \(size)",
                center.map { $0.blueComponent > 0.85 && $0.redComponent < 0.1 } == true && padding == nil)
            check(
                "Annotation hits the selected blue patch at \(size)",
                line.map { $0.redComponent > 0.75 && $0.blueComponent < 0.6 } == true)
        }
    }

    private static func snapshot(_ page: WebController) async -> NSImage? {
        await withCheckedContinuation { continuation in
            page.takeSnapshot { continuation.resume(returning: $0) }
        }
    }

    private static func snapshotIsRed(_ image: NSImage) -> Bool {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
            rep.pixelsWide > 20, rep.pixelsHigh > 20
        else { return false }
        var red = 0
        let x0 = rep.pixelsWide / 2 - 5
        let y0 = rep.pixelsHigh / 2 - 5
        for x in x0..<(x0 + 10) {
            for y in y0..<(y0 + 10) {
                guard let color = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                if color.redComponent > 0.7, color.greenComponent < 0.2, color.blueComponent < 0.2 {
                    red += 1
                }
            }
        }
        return red > 50
    }

    private static func enterText(_ text: String, field: AnyObject?, in sheet: NSWindow) async -> Bool {
        guard let field = field as? NSAccessibilityProtocol else { return false }
        sheet.makeKeyAndOrderFront(nil)
        field.setAccessibilityFocused(true)
        guard
            await IntegrationRunner.waitFor({
                field.isAccessibilityFocused() && sheet.firstResponder is NSTextView
            })
        else { return false }
        return replaceFocusedText(text, in: sheet)
    }

    static func replaceFocusedText(_ text: String, in window: NSWindow) -> Bool {
        guard let editor = window.firstResponder as? NSTextView, editor.isEditable else { return false }
        editor.insertText(
            text, replacementRange: NSRange(location: 0, length: (editor.string as NSString).length))
        return editor.string == text
    }

    /// Sample the exposed workspace background in the gutter to the right of the page.
    private static func windowBackground(_ window: NSWindow, matches hex: String) -> Bool {
        guard let bounds = window.contentView?.bounds else { return false }
        return windowColor(window, at: CGPoint(x: bounds.maxX - 5, y: bounds.midY), matches: hex)
    }

    static func windowColor(_ window: NSWindow, at point: CGPoint, matches hex: String) -> Bool {
        guard let view = window.contentView, let rgb = SpaceThemeColor.rgb(hex: hex) else { return false }
        let patch = CGRect(x: point.x - 1.5, y: point.y - 1.5, width: 3, height: 3)
        guard let image = view.bitmapImageRepForCachingDisplay(in: patch) else { return false }
        view.cacheDisplay(in: patch, to: image)
        // cacheDisplay stores display RGB components even when AppKit labels the bitmap as calibrated RGB.
        guard let pixel = image.colorAt(x: image.pixelsWide / 2, y: image.pixelsHigh / 2),
            let display = window.screen?.colorSpace,
            let expected = NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
                .usingColorSpace(display)
        else { return false }
        return pixel.alphaComponent > 0.95 && abs(pixel.redComponent - expected.redComponent) < 0.015
            && abs(pixel.greenComponent - expected.greenComponent) < 0.015
            && abs(pixel.blueComponent - expected.blueComponent) < 0.015
    }

    static func windowColor(
        inStripOfRow frame: NSRect, from start: CGFloat, width: CGFloat, in window: NSWindow,
        matches hex: String
    ) -> Bool {
        guard let band = strip(ofRow: frame, from: start, width: width, in: window),
            let rgb = SpaceThemeColor.rgb(hex: hex), let display = window.screen?.colorSpace,
            let expected = NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
                .usingColorSpace(display)
        else { return false }
        return (0..<band.pixelsWide).contains { column in
            guard let pixel = band.colorAt(x: column, y: band.pixelsHigh / 2) else { return false }
            return pixel.alphaComponent > 0.95 && abs(pixel.redComponent - expected.redComponent) < 0.015
                && abs(pixel.greenComponent - expected.greenComponent) < 0.015
                && abs(pixel.blueComponent - expected.blueComponent) < 0.015
        }
    }

    /// 「资源缓存」: the rule typed into Settings is the one the pages receive, and it reaches disk.
    private static func checkStaticCacheSettings(
        store: BrowserStore, sheet: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let prefix = "https://chatgpt.com/cdn/assets/"
        let previous = store.state.staticResourceCacheRules
        defer { store.change { $0.staticResourceCacheRules = previous } }
        let prefixField = control("缓存网址前缀", role: .textField, in: sheet)
        let daysField = control("缓存有效期天数", role: .textField, in: sheet)
        check("The resource cache chapter offers a prefix and a validity field", prefixField != nil && daysField != nil)
        // Typing needs the app active, as it would for the person at the keyboard. Only the scheme
        // and the host are typed in capitals; a path keeps its case.
        NSApp.activate(ignoringOtherApps: true)
        let active = await IntegrationRunner.waitFor { NSApp.isActive && sheet.isKeyWindow }
        let entered = await enterText("  HTTPS://CHATGPT.COM/cdn/assets/  ", field: prefixField, in: sheet)
        let daysEntered = await enterText("45", field: daysField, in: sheet)
        let enabled = await IntegrationRunner.waitFor { buttonEnabled("添加缓存规则", in: sheet) == true }
        check(
            "A valid prefix and validity enable the Add rule button",
            active && entered && daysEntered && enabled)
        await press("添加缓存规则", in: sheet)
        guard let rule = StaticResourceCacheRule(urlPrefix: prefix, maxAgeDays: 45) else {
            check("Settings normalizes and saves a static resource cache rule", false)
            return
        }
        let saved = await IntegrationRunner.waitFor { store.state.staticResourceCacheRules == [rule] }
        let disk = try await store.saveNow() ? store.repository.load() : nil
        check(
            "Settings normalizes and saves a static resource cache rule",
            saved && disk?.staticResourceCacheRules == [rule])
        let typed = await enterText("cdn/assets", field: prefixField, in: sheet)
        let refused = await IntegrationRunner.waitFor { buttonEnabled("添加缓存规则", in: sheet) == false }
        check("An invalid prefix is explained instead of saved", typed && refused)
        await press("删除缓存规则 \(prefix)", in: sheet)
        let removed = await IntegrationRunner.waitFor { store.state.staticResourceCacheRules?.isEmpty != false }
        check("Settings removes a static resource cache rule", removed)
    }

    private static func checkTabStyleSettings(
        store: BrowserStore, window: NSWindow, sheet: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let prefix = "https://style.example.test/team/"
        let color = "C3EBDD"
        let space = store.state.currentSpace
        var row = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "Styled row fixture", url: prefix + "row",
            location: .pinned)
        row.customTitle = row.title
        var tile = BrowserTab(
            spaceID: space.id, profileID: space.profileID, title: "Styled favorite fixture",
            url: prefix + "tile",
            location: .favorite)
        tile.arcIcon = .object(["emoji_v2": .string("🌱")])
        let rules = store.state.tabStyleRules
        store.change { $0.tabs.append(contentsOf: [row, tile]) }
        defer {
            store.change {
                $0.remove(row.id)
                $0.remove(tile.id)
                $0.tabStyleRules = rules
            }
        }
        let entered = await enterText(prefix, field: control("网址前缀", role: .textField, in: sheet), in: sheet)
        let enteredColor = await enterText(
            "#" + color, field: control("标签背景色", role: .textField, in: sheet), in: sheet)
        await press("选择图标前缀…", in: sheet)
        guard await IntegrationRunner.waitFor({ sheet.attachedSheet != nil }),
            let picker = sheet.attachedSheet
        else {
            check("Settings opens the shared icon picker for a URL prefix", false)
            return
        }
        await press("星标", in: picker)
        let chosen = await IntegrationRunner.waitFor { buttonEnabled("应用", in: picker) == true }
        await press(chosen ? "应用" : "取消", in: picker)
        let closed = await IntegrationRunner.waitFor { sheet.attachedSheet == nil }
        await press("添加样式规则", in: sheet)
        let painted = await IntegrationRunner.waitFor {
            sidebarAppearance(row, in: window, matching: color)?.matchesColor == true
                && sidebarAppearance(tile, in: window, matching: color)?.matchesColor == true
        }
        let rule = store.state.tabStyle(for: tile)
        let plain = ImageRenderer(content: TabGlyph(store: store, tab: tile, favorite: true)).cgImage
        let styled = ImageRenderer(content: TabGlyph(store: store, tab: tile, favorite: true, style: rule))
            .cgImage
        let disk = try await store.saveNow() ? store.repository.load() : nil
        check(
            "A rule added in Settings paints both sidebar layouts and prefixes the existing Favorite icon",
            entered && enteredColor && chosen && closed && painted
                && rule?.iconPrefix == .object(["symbol": .string("star")])
                && disk?.tabStyle(for: tile) == rule
                && disk?.tab(tile.id)?.arcIcon == tile.arcIcon && (styled?.width ?? 0) > (plain?.width ?? 0))

        await press("编辑样式 " + prefix, in: sheet)
        let editing = await IntegrationRunner.waitFor {
            let field = control("网址前缀", role: .textField, in: sheet) as? NSAccessibilityProtocol
            return field?.accessibilityValue() as? String == prefix
        }
        let newColor = "273951"
        let edited = await enterText(
            "#" + newColor, field: control("标签背景色", role: .textField, in: sheet), in: sheet)
        await press("保存样式修改", in: sheet)
        let repainted = await IntegrationRunner.waitFor {
            sidebarAppearance(tile, in: window, matching: newColor)?.matchesColor == true
        }
        check(
            "Editing a URL style in Settings repaints the existing Favorite", editing && edited && repainted)
        let destination = "arc://tab-style-fixture/elsewhere"
        store.controller(row).load(destination)
        let navigated = await IntegrationRunner.waitFor {
            guard store.tab(row.id)?.url == destination,
                let appearance = sidebarAppearance(row, in: window, matching: newColor)
            else { return false }
            return !appearance.matchesColor && !appearance.value.contains(prefix)
        }
        check("A pinned tab drops the URL style when WebKit navigates away", navigated)
        await press("删除样式 " + prefix, in: sheet)
        let cleared = await IntegrationRunner.waitFor {
            guard let appearance = sidebarAppearance(tile, in: window, matching: newColor) else {
                return false
            }
            return !appearance.matchesColor && !appearance.value.contains(prefix)
                && store.state.tabStyle(for: tile) == nil
        }
        check("Deleting a URL style in Settings clears the existing Favorite", cleared)
    }

    /// The「一直保持打开」list takes a URL prefix through the form. The page clock reads it
    /// from there: a page under the prefix keeps running and keeps its controller, while the
    /// page beside it on the same host is given back to the clock.
    private static func checkResidentWebsiteSettings(
        store: BrowserStore, sheet: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        let origin = "http://127.0.0.1:\(port)"
        let prefix = "http://127.0.0.1/app/"
        let previous = store.state.residentWebsites
        let selected = store.selectedTab?.id
        let space = store.state.currentSpace
        let old = Date().addingTimeInterval(-3 * 3600)
        func page(_ name: String, _ path: String) -> BrowserTab {
            BrowserTab(
                spaceID: space.id, profileID: space.profileID, title: name, url: origin + path,
                location: .pinned, now: old)
        }
        let under = page("Resident prefix fixture", "/app/page")
        let beside = page("Resident sibling fixture", "/other/page")
        store.change { $0.tabs.append(contentsOf: [under, beside]) }
        defer {
            store.change { state in
                state.remove(under.id)
                state.remove(beside.id)
                state.residentWebsites = previous
                if let selected { state.select(selected) }
            }
            for id in [under.id, beside.id] { store.controllers.removeValue(forKey: id)?.dispose() }
        }
        _ = await press("标签页", identifier: InterfaceID.settingsCategory(.tabs), in: sheet)
        let addressField = "resident-website-address"
        func typeAddress(_ value: String) async -> Bool {
            await enterText(value, field: control("网站地址", role: .textField, in: sheet, identifier: addressField), in: sheet)
        }
        func shows(_ message: String) async -> Bool {
            await IntegrationRunner.waitFor { control(message, role: .staticText, in: sheet) != nil }
        }
        // The chapter scrolls with animation. A real mouse-up must land on the
        // same button as the mouse-down, even on the first click after the jump.
        sheet.makeKeyAndOrderFront(nil)
        var lastPoint: NSPoint?
        var stableSince = ContinuousClock.now
        let ready = await IntegrationRunner.waitFor {
            guard let point = hittableButtonPoint("添加网站地址", in: sheet) else { return false }
            if point != lastPoint {
                lastPoint = point
                stableSince = .now
            }
            return sheet.isKeyWindow && stableSince.duration(to: .now) >= .milliseconds(250)
        }
        let empty = await clickButton("添加网站地址", in: sheet)
        let requested = await shows("请输入网站地址")
        let focused = await IntegrationRunner.waitFor {
            control("网站地址", role: .textField, in: sheet, identifier: addressField)?.isAccessibilityFocused?() == true
        }
        check("Clicking Add with an empty website field explains what to enter", ready && empty && requested)
        check("An empty submission focuses the website field", focused)
        let invalid = await typeAddress("ftp://example.test")
        _ = await clickButton("添加网站地址", in: sheet)
        let explained = await shows("请输入有效的 HTTP 或 HTTPS 地址，例如 https://example.com")
        check("An invalid website shows feedback and leaves the rules alone",
            invalid && explained && store.state.residentWebsites == previous)
        let website = "https://resident.example.test"
        let valid = await typeAddress("resident.example.test/path")
        let clicked = await clickButton("添加网站地址", in: sheet)
        let listed = await shows(website)
        let saved = try await store.saveNow() ? store.repository.load() : nil
        check("Clicking Add saves the website and displays its normalized address",
            valid && clicked && listed && saved?.keepsResident(website) == true)
        let repeated = await typeAddress(website)
        _ = await clickButton("添加网站地址", in: sheet)
        let duplicate = await shows("这条规则已存在")
        check("Adding the same site again explains the duplicate",
            repeated && duplicate && store.state.residentWebsites?.filter { $0.fullAddress == website }.count == 1)
        let entered = await enterText(
            prefix, field: control("", role: .textField, in: sheet, identifier: "resident-website-prefix"),
            in: sheet)
        let added = await clickButton("添加网址前缀", in: sheet)
        let prefixListed = await shows(prefix)
        let entry = store.state.residentWebsites?.first { $0.fullAddress == prefix }
        let disk = try await store.saveNow() ? store.repository.load() : nil
        check(
            "Settings adds a URL prefix to the sites that stay open and saves it",
            entered && added && prefixListed && entry != nil
                && store.state.keepsResident(origin + "/app/page")
                && !store.state.keepsResident(origin + "/other/page")
                && disk?.residentWebsites == store.state.residentWebsites)
        store.select(under.id)
        let loadedUnder = await IntegrationRunner.waitFor { server.seen("/app/page") }
        store.select(beside.id)
        let loadedBeside = await IntegrationRunner.waitFor { server.seen("/other/page") }
        store.select(selected ?? under.id)
        let running = await IntegrationRunner.waitFor {
            (store.controllers[under.id] as? WebController)?.keepsRunningWhenIdle == true
                && (store.controllers[beside.id] as? WebController)?.keepsRunningWhenIdle == false
        }
        // Both pages have been left long enough to rest, as far as the clock is told.
        store.change { state in
            for id in [under.id, beside.id] {
                if let index = state.tabs.firstIndex(where: { $0.id == id }) {
                    state.tabs[index].lastUsedAt = old
                    state.tabs[index].suspended = true
                }
            }
        }
        store.trimControllers()
        let kept = store.controllers[under.id]
        check(
            "A page under the prefix keeps running and keeps its controller, while the page beside it is released",
            loadedUnder && loadedBeside && running && kept?.isDisposed == false
                && store.controllers[beside.id] == nil)
        let removed = await press(
            "删除", identifier: "resident-website-remove-\(entry?.id.uuidString ?? "")", in: sheet)
        let released = await IntegrationRunner.waitFor {
            !store.state.keepsResident(origin + "/app/page")
                && (store.controllers[under.id] as? WebController)?.keepsRunningWhenIdle != true
        }
        check(
            "Deleting the prefix in Settings hands those addresses back to the clock",
            removed && released && control(prefix, role: .staticText, in: sheet) == nil)
    }

    private static func checkLiveSettings(
        store: BrowserStore, window: NSWindow, sheet: NSWindow, otherSpace: UUID,
        check: (String, Bool) -> Void
    ) async throws {
        let command = BrowserCommands.definition(.toggleSidebar)
        let currentSpace = store.state.currentSpaceID
        guard let other = store.state.spaces.first(where: { $0.id == otherSpace }) else {
            throw StateError.invalid("Missing comparison Space")
        }
        let custom = "124C82"
        let initial = windowBackground(window, matches: store.state.currentSpace.color)
        let preset = await choose("杏桃", from: "Space 配色", in: sheet)
        let presetPainted = await IntegrationRunner.waitFor { windowBackground(window, matches: "F0D2C2") }
        check("Choosing a Space preset repaints the open workspace", initial && preset && presetPainted)

        let colorField = control("背景色", role: .textField, in: sheet)
        let enteredColor = await enterText("#" + custom.lowercased(), field: colorField, in: sheet)
        let valid = await IntegrationRunner.waitFor { buttonEnabled("应用背景色", in: sheet) == true }
        if valid { _ = control("应用背景色", role: .button, in: sheet)?.accessibilityPerformPress?() }
        let customSelected = await IntegrationRunner.waitFor {
            let picker = control("Space 配色", role: .popUpButton, in: sheet) as? NSAccessibilityProtocol
            return picker?.accessibilityValue() as? String == "自定义（#\(custom)）"
        }
        let customPainted = await IntegrationRunner.waitFor { windowBackground(window, matches: custom) }
        check(
            "Applying a custom Space color repaints the same window while Settings is open",
            enteredColor && valid && customSelected && customPainted)

        let picked = await choose(command.title, from: "命令", in: sheet)
        let keyField = control("按键", role: .textField, in: sheet)
        let existingKey = await IntegrationRunner.waitFor {
            (keyField as? NSAccessibilityProtocol)?.accessibilityValue() as? String == "s"
        }
        check("The shortcut editor displays the selected command's existing key", picked && existingKey)
        let enteredKey = await enterText("u", field: keyField, in: sheet)
        _ = control("保存快捷键", role: .button, in: sheet)?.accessibilityPerformPress?()
        let showsKey = await IntegrationRunner.waitFor {
            let item = NSApp.mainMenu?.items.compactMap(\.submenu).flatMap(\.items).first {
                $0.representedObject as? String == command.id.rawValue
            }
            return item?.keyEquivalent == "u" && item?.keyEquivalentModifierMask == .command
        }
        check(
            "Saving a shortcut updates the installed menu while Settings is open",
            picked && enteredKey && showsKey)
        _ = control("完成", role: .button, in: sheet)?.accessibilityPerformPress?()
        let closed = await IntegrationRunner.waitFor { window.attachedSheet == nil && window.isKeyWindow }
        if !closed { store.library = nil }
        let visible = store.state.sidebarVisible
        let oldKey = performCommandKey("s")
        let newKey = performCommandKey("u")
        check(
            "Only the new menu shortcut toggles the sidebar without relaunching",
            closed && !oldKey && newKey && store.state.sidebarVisible != visible)
        if store.state.sidebarVisible != visible { _ = store.perform(.toggleSidebar) }

        store.change { $0.switchSpace(otherSpace) }
        let otherPainted = await IntegrationRunner.waitFor {
            store.state.currentSpaceID == other.id && store.state.currentSpace.color == other.color
                && windowBackground(window, matches: other.color)
        }
        store.change { $0.switchSpace(currentSpace) }
        let restored = await IntegrationRunner.waitFor { windowBackground(window, matches: custom) }
        check("Switching Spaces renders their individual colors in the same window", otherPainted && restored)

        let disk = try await store.saveNow() ? store.repository.load() : nil
        let shortcut = disk.map { command.effectiveShortcut(in: $0) }
        check(
            "The shortcut and custom Space color from Settings survive a disk reload",
            shortcut?.key == "u" && shortcut?.modifiers == .command && disk?.currentSpace.color == custom
                && disk?.currentSpace.arcTheme?["background"]
                    == SpaceThemeColor.applying(hex: custom, to: nil)?["background"]
        )
    }

    private static func cookiePairs(_ dataStore: WKWebsiteDataStore) async -> [String] {
        await withCheckedContinuation { continuation in
            var resumed = false
            func finish(_ cookies: [HTTPCookie]) {
                guard !resumed else { return }
                resumed = true
                continuation.resume(returning: cookies.map { "\($0.name)=\($0.value)" })
            }
            dataStore.httpCookieStore.getAllCookies { finish($0) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { finish([]) }
        }
    }

    static func run(store: BrowserStore, delegate: AppDelegate, output: URL) async {
        var checks: [ArcVerificationCheck] = []
        func record(_ item: ArcVerificationCheck) {
            checks.append(item)
            // A later step can stop the process before the final write. Keep every
            // assertion that already ran.
            try? VerificationFiles.write(checks, to: output)
        }
        func finish() async {
            let probe =
                checks.contains(where: { !$0.passed })
                ? await InterfaceProbe.snapshot(store: store, window: delegate.window) : nil
            try? VerificationFiles.write(checks, to: output, probe: probe)
        }
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        do {
            guard ProcessInfo.processInfo.environment["ARC_REPLICA_DISABLE_NETWORK"] == "1" else {
                throw StateError.invalid("Runtime checks require disabled external navigation")
            }
            if CommandLine.arguments.contains("--little-arc-only") {
                try await checkLittleArc(store: store, delegate: delegate, output: output, record: record)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--tools-only") {
                try await checkTools(store: store, window: delegate.window, output: output, record: record)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--web-context-menu-only") {
                try await checkWebContextMenu(window: delegate.window, check: check)
                try await checkInspectorDock(store: store, check: check)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--page-find-only") {
                try await checkPageFind(store: store, window: delegate.window, check: check)
                try await checkFindControls(store: store, window: delegate.window, check: check)
                try await checkLongPageFind(store: store, window: delegate.window, check: check)
                if CommandLine.arguments.contains("--page-find-idle") {
                    try await checkFindIdle(store: store, window: delegate.window, check: check)
                }
                check("Find checks never present a window", !delegate.window.isVisible)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--space-bar-only") {
                try await checkSpaceBar(store: store, window: delegate.window, output: output, record: record)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--space-cookies-only") {
                try await checkSpaceCookies(store: store, window: delegate.window, output: output, record: record)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--static-cache-only") {
                try await checkStaticResourceCache(store: store, window: delegate.window, output: output, record: record)
                store.library = .settings
                if await IntegrationRunner.waitFor({ delegate.window.attachedSheet != nil }),
                    let sheet = delegate.window.attachedSheet
                {
                    _ = control("", role: .button, in: sheet, identifier: InterfaceID.settingsCategory(.resourceCache))?
                        .accessibilityPerformPress?()
                    try await checkStaticCacheSettings(store: store, sheet: sheet, check: check)
                } else {
                    check("Settings opens its resource cache chapter", false)
                }
                store.library = nil
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--website-automation-only") {
                try await checkWebsiteAutomation(store: store, window: delegate.window, check: check)
                try await checkWebsiteCurl(store: store, window: delegate.window, output: output, record: record)
                check("The automation run never presents a window", !delegate.window.isVisible)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if ArcReplicaApplication.checkingHeadlessRuntime {
                try await checkFailedReload(store: store, window: delegate.window, check: check)
                try await checkSidebarKeepActive(store: store, window: delegate.window, check: check)
                await checkTaggedPageLoads(store: store, check: check)
                check("The isolated activity run never presents a window", !delegate.window.isVisible)
                try VerificationFiles.write(checks, to: output)
                return
            }
            if CommandLine.arguments.contains("--resident-websites-only") {
                store.library = .settings
                guard await IntegrationRunner.waitFor({ delegate.window.attachedSheet != nil }),
                    let sheet = delegate.window.attachedSheet else { throw StateError.invalid("设置窗口未打开") }
                try await checkResidentWebsiteSettings(store: store, sheet: sheet, check: check)
                store.library = nil
                _ = await IntegrationRunner.waitFor { delegate.window.attachedSheet == nil }
                await finish()
                return
            }
            if CommandLine.arguments.contains("--sidebar-selection-only") {
                try await checkSidebarKeepActive(store: store, window: delegate.window, check: check)
                await checkSelectionWell(store: store, window: delegate.window, output: output, record: record)
                await finish()
                return
            }
            if CommandLine.arguments.contains("--sidebar-hover-only") {
                await checkSidebarHoverWidth(store: store, window: delegate.window, output: output, record: record)
                await finish()
                return
            }
            check(
                "Every command has exactly one definition",
                Set(BrowserCommands.definitions.map(\.id)) == Set(BrowserCommandID.allCases)
                    && BrowserCommands.definitions.count == BrowserCommandID.allCases.count)
            let passkeyAccess = store.passkeyAccess
            passkeyAccess.refresh()
            let profile = Bundle.main.bundleURL.appendingPathComponent("Contents/embedded.provisionprofile")
            guard let task = SecTaskCreateFromSelf(nil) else {
                throw StateError.invalid("Cannot check the running app's signing entitlements")
            }
            let entitled =
                SecTaskCopyValueForEntitlement(task, BrowserPasskeyAccess.entitlement, nil) as? Bool == true
            check(
                "A build with a browser provisioning profile has the effective passkey entitlement",
                !FileManager.default.fileExists(atPath: profile.path) || entitled)
            if entitled {
                let state = ASAuthorizationWebBrowserPublicKeyCredentialManager()
                    .authorizationStateForPlatformCredentials
                check(
                    "Provisioned browser reflects the macOS passkey decision without prompting",
                    passkeyAccess.authorizationState == state
                        && passkeyAccess.canRequest == (state == .notDetermined)
                        && !passkeyAccess.requesting)
            } else {
                passkeyAccess.requestAccess()
                check(
                    "Local build cannot issue a browser passkey request",
                    passkeyAccess.authorizationState == nil && !passkeyAccess.canRequest
                        && !passkeyAccess.requesting)
            }
            guard let appMenu = NSApp.mainMenu?.items.first?.submenu,
                let settings = appMenu.items.first(where: {
                    $0.representedObject as? String == BrowserCommandID.settings.rawValue
                })
            else { throw StateError.invalid("Settings command missing from app menu") }
            let profileA = store.state.currentSpace.profileID
            let spaceA = store.state.currentSpaceID
            var profileB = UUID()
            var spaceB = UUID()
            store.change {
                profileB = $0.addProfile(name: "Other")
                spaceB = $0.addSpace(title: "Other", profileID: profileB)
                $0.switchSpace(spaceA)
            }
            appMenu.performActionForItem(at: appMenu.index(of: settings))
            let settingsReady = await IntegrationRunner.waitFor {
                guard let sheet = delegate.window.attachedSheet else { return false }
                return buttonEnabled("自动填充设置…", in: sheet) != nil
            }
            guard settingsReady, let sheet = delegate.window.attachedSheet else {
                store.library = nil
                _ = await IntegrationRunner.waitFor { delegate.window.attachedSheet == nil }
                throw StateError.invalid("Password settings controls missing from the settings sheet")
            }
            check(
                "The application menu opens Settings with the system AutoFill action enabled",
                store.library == .settings && buttonEnabled("自动填充设置…", in: sheet) == true)
            let hasPasswordsApp =
                NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Passwords") != nil
            check(
                "Settings offers the Passwords app when it is installed",
                buttonEnabled("打开“密码”", in: sheet) == (hasPasswordsApp ? true : nil))
            check(
                "The passkey permission button reflects the running browser's authorization state",
                buttonEnabled("申请访问通行密钥", in: sheet) == passkeyAccess.canRequest)
            check(
                "Settings exposes the Profile archive picker and its help",
                control("标签页自动归档时间", role: .popUpButton, in: sheet) != nil
                    && buttonEnabled("关于自动归档", in: sheet) == true)
            let pickedProfile = await choose("Other", from: "编辑 Profile", in: sheet)
            let inherited = await IntegrationRunner.waitFor {
                let picker = control("标签页自动归档时间", role: .popUpButton, in: sheet) as? NSAccessibilityProtocol
                return (picker?.accessibilityValue() as? String)?.hasPrefix("跟随默认") == true
            }
            let pickedInterval = await choose("24 小时", from: "标签页自动归档时间", in: sheet)
            check(
                "Editing another Profile's archive interval preserves the active Space and its timing",
                pickedProfile && inherited && pickedInterval
                    && store.state.archiveAfterHours(for: profileB) == 24
                    && store.state.archiveAfterHours == 12 && store.state.currentSpaceID == spaceA)
            let idle = BrowserTab(
                spaceID: spaceB, profileID: profileB, title: "Idle fixture",
                url: "about:blank", now: Date().addingTimeInterval(-18 * 3600))
            store.change { $0.tabs.append(idle) }
            let preview = await choose("12 小时", from: "标签页自动归档时间", in: sheet)
            let awaitingApply = await IntegrationRunner.waitFor { buttonEnabled("应用归档设置", in: sheet) == true }
            check(
                "A shorter archive interval previews its effect before mutation",
                preview && awaitingApply
                    && store.tab(idle.id) != nil && store.state.archiveAfterHours(for: profileB) == 24)
            _ = control("应用归档设置", role: .button, in: sheet)?.accessibilityPerformPress?()
            let archived = await IntegrationRunner.waitFor {
                store.tab(idle.id) == nil && buttonEnabled("撤销归档设置", in: sheet) == true
            }
            _ = control("撤销归档设置", role: .button, in: sheet)?.accessibilityPerformPress?()
            let undone = await IntegrationRunner.waitFor {
                store.tab(idle.id) != nil && store.state.archiveAfterHours(for: profileB) == 24
            }
            check("Settings undo restores the archived tab and the former interval", archived && undone)
            try await checkTabStyleSettings(store: store, window: delegate.window, sheet: sheet, check: check)
            _ = control("", role: .button, in: sheet, identifier: InterfaceID.settingsCategory(.resourceCache))?
                .accessibilityPerformPress?()
            try await checkStaticCacheSettings(store: store, sheet: sheet, check: check)
            try await checkResidentWebsiteSettings(store: store, sheet: sheet, check: check)
            try await checkLiveSettings(
                store: store, window: delegate.window, sheet: sheet, otherSpace: spaceB, check: check)
            await checkSettingsOutline(in: sheet, check: check)
            await checkSettingsFeedback(store: store, sheet: sheet, check: check)
            let sidebarBeforeCommand = store.state.sidebarVisible
            check(
                "Shared command executes the domain mutation",
                store.perform(.toggleSidebar) && store.state.sidebarVisible != sidebarBeforeCommand)
            store.perform(.toggleSidebar)
            await checkSidebarRestingScroll(
                store: store, window: delegate.window, spaceA: spaceA, profileA: profileA,
                spaceB: spaceB, profileB: profileB, check: check)
            await checkSidebarHoverWidth(store: store, window: delegate.window, output: output, record: record)
            await checkSidebarResize(store: store, window: delegate.window, check: check)
            await checkToolbarAddresses(store: store, window: delegate.window, check: check)
            await checkPageQR(store: store, window: delegate.window, check: check)
            try await checkWebsiteAutomation(store: store, window: delegate.window, check: check)
            let sidebarInteractionPointer = await parkPointerInSidebar(
                in: delegate.window, width: store.state.sidebarWidth)
            try await checkSidebarKeepActive(store: store, window: delegate.window, check: check)
            await checkSidebarTabCommands(store: store, window: delegate.window, check: check)
            await checkTaggedPageLoads(store: store, check: check)
            let folder = TabFolder(spaceID: spaceA, title: "Sidebar folder fixture")
            var pinned = BrowserTab(
                spaceID: spaceA, profileID: profileA, title: "Sidebar pinned fixture",
                url: "about:blank", location: .pinned)
            pinned.folderID = folder.id
            let today = BrowserTab(
                spaceID: spaceA, profileID: profileA, title: "Sidebar Today fixture",
                url: "about:blank")
            let pinnedCloseTitle = "关闭页面：\(pinned.title)"
            let todayCloseTitle = "归档标签：\(today.title)"
            store.change {
                $0.folders.append(folder)
                $0.tabs.append(contentsOf: [pinned, today])
                $0.select(today.id)
            }
            let clickedPinned = await clickButton(pinnedCloseTitle, in: delegate.window)
            let closedPinned = await IntegrationRunner.waitFor {
                store.tab(pinned.id)?.suspended == true
                    && control(pinnedCloseTitle, role: .button, in: delegate.window) == nil
            }
            check(
                "Clicking a background pinned tab's close target closes its page and keeps the pin",
                clickedPinned && closedPinned && store.tab(pinned.id)?.location == .pinned
                    && store.selectedTab?.id == today.id)
            let unpinHint = SidebarHoverTip.closedPinHint
            let closedPinShowsHint = await IntegrationRunner.waitFor {
                control(pinned.title, role: .button, in: delegate.window)?.accessibilityHelp?()?
                    .contains(unpinHint) == true
            }
            check("The closed pinned tab offers the context-menu unpin hint", closedPinShowsHint)
            let closedPin = store.tab(pinned.id)
            let neighborOrder = store.state.tabs.map(\.id)
            let removedFromMenu = await removeClosedPin(pinned.title, in: delegate.window)
            let removed = removedFromMenu && store.tab(pinned.id) == nil
            let clickedUndo = await clickButton("撤销移除固定项", in: delegate.window)
            let restored = await IntegrationRunner.waitFor { store.tab(pinned.id) == closedPin }
            print(
                "Sidebar undo fixture:", removedFromMenu, removed, clickedUndo, restored,
                closedPin?.suspended == true,
                closedPin?.folderID == folder.id, store.state.tabs.map(\.id) == neighborOrder,
                store.selectedTab?.id == today.id)
            check(
                "Undo restores the suspended pin in place without changing the reading tab",
                removed && clickedUndo && restored && closedPin?.suspended == true
                    && closedPin?.folderID == folder.id
                    && store.state.tabs.map(\.id) == neighborOrder && store.selectedTab?.id == today.id)
            let filler = (0..<36).map { i in
                var tab = BrowserTab(
                    spaceID: spaceA, profileID: profileA, title: "Scroll fixture \(i)",
                    url: "about:blank", location: .pinned)
                tab.sortIndex = i
                return tab
            }
            store.change { state in
                guard let i = state.folders.firstIndex(where: { $0.id == folder.id }) else { return }
                state.folders[i].collapsed = true
                state.folders[i].sortIndex = filler.count + 1
                state.tabs.append(contentsOf: filler)
            }
            store.typeTravelQuery = pinned.title
            let previewOnly =
                store.typeTravelMatch?.id == pinned.id && store.selectedTab?.id == today.id
                && store.state.folders.first(where: { $0.id == folder.id })?.collapsed == true
            store.activateTypeTravel()
            check(
                "Type Travel previews without navigation and reveals the confirmed folder tab",
                previewOnly && store.selectedTab?.id == pinned.id && store.sidebarReveal?.row == pinned.id
                    && store.state.folders.first(where: { $0.id == folder.id })?.collapsed == false)
            let reopenedPinned = await IntegrationRunner.waitFor {
                store.tab(pinned.id)?.suspended == false
                    && buttonEnabled(pinnedCloseTitle, in: delegate.window) == true
            }
            check("Reopening the pinned page restores its sidebar close button", reopenedPinned)
            let reopenedPinHidesHint = await IntegrationRunner.waitFor {
                guard let button = control(pinned.title, role: .button, in: delegate.window) else {
                    return false
                }
                return button.accessibilityHelp?()?.contains(unpinHint) != true
            }
            check("Reopening the pinned tab removes the unpin hint", reopenedPinHidesHint)
            let rowInViewport = await IntegrationRunner.waitFor {
                guard
                    let frame = control(pinned.title, role: .button, in: delegate.window)?
                        .accessibilityFrame?(),
                    let point = delegate.window.contentView?.accessibilityHitTest(
                        NSPoint(x: frame.midX, y: frame.midY))
                else { return false }
                return (point as AnyObject).accessibilityLabel?() == pinned.title
                    || (point as AnyObject).accessibilityTitle?() == pinned.title
            }
            check("Confirmed search scrolls the offscreen tab into the sidebar hit area", rowInViewport)
            store.change { state in
                if let i = state.folders.firstIndex(where: { $0.id == folder.id }) {
                    state.folders[i].sortIndex = -1
                    state.folders[i].collapsed = true
                }
                state.select(today.id)
            }
            if let scroll = sidebarScroll(in: delegate.window) { scrollToFraction(scroll, 1) }
            let folderOffscreen = await IntegrationRunner.waitFor {
                hittable("新标签页", in: delegate.window) && !hittable(folder.title, in: delegate.window)
            }
            store.typeTravelQuery = pinned.title
            store.activateTypeTravel()
            let revealed = await IntegrationRunner.waitFor { hittable(pinned.title, in: delegate.window) }
            check(
                "Search reveals a tab inside a collapsed folder above the visible rows",
                folderOffscreen && revealed && store.selectedTab?.id == pinned.id)
            let fillerIDs = Set(filler.map(\.id))
            store.change { $0.tabs.removeAll { fillerIDs.contains($0.id) } }
            let clickedToday = await clickButton(todayCloseTitle, in: delegate.window)
            let archivedToday = await IntegrationRunner.waitFor {
                store.tab(today.id) == nil && store.state.archive.contains { $0.tab.id == today.id }
            }
            print(
                "Sidebar archive fixture:", clickedToday, archivedToday, store.selectedTab?.id == pinned.id,
                hittable(todayCloseTitle, in: delegate.window))
            check(
                "Clicking a background Today tab's close target archives that tab",
                clickedToday && archivedToday && store.selectedTab?.id == pinned.id)
            store.change { state in
                state.remove(pinned.id)
                state.remove(today.id)
                state.archive.removeAll { $0.tab.id == today.id }
                state.profiles[0].searchURLTemplate = "https://first.example.test/?q={searchTerms}"
            }
            await checkFolderMenu(store: store, window: delegate.window, check: check)
            await checkSidebarKeys(store: store, window: delegate.window, check: check)
            try await checkSidebarHierarchy(store: store, window: delegate.window, check: check)
            await checkTagFilter(store: store, window: delegate.window, check: check)
            await checkSelectionWell(store: store, window: delegate.window, output: output, record: record)
            await checkRowSlide(store: store, window: delegate.window, check: check)
            if let sidebarInteractionPointer {
                restorePointer(sidebarInteractionPointer.original, ifStillAt: sidebarInteractionPointer.target)
            }
            var child: NSWindow? = delegate.littleWindows.open(store: store)
            var controller: BrowserSession? = delegate.littleWindows.controller(for: child!)
            check("Little window is owned by one coordinator", delegate.littleWindows.windows.count == 1)
            check(
                "Little window uses its captured profile data store",
                (controller as? WebController)?.web.configuration.websiteDataStore.identifier == nil)
            store.change { state in
                state.switchSpace(spaceB)
                state.profiles[state.profiles.firstIndex { $0.id == profileB }!].searchURLTemplate =
                    "https://second.example.test/?q={searchTerms}"
            }
            check(
                "Little search remains in the source profile after a Space switch",
                store.state.searchURL("words", profileID: controller!.profileID)?.host == "first.example.test"
            )
            try await IntegrationRunner.navigation(controller!) {
                (controller as! WebController).web.load(URLRequest(url: URL(string: "about:blank")!))
            }
            check(
                "Little promotion opens in its original profile",
                store.promoteTransient(controller!) && store.state.selectedTab?.profileID == profileA)
            check("Little promotion selects a matching Space", store.state.currentSpaceID == spaceA)
            child?.close()
            check("Closing Little releases the coordinator entry", delegate.littleWindows.windows.isEmpty)
            check(
                "Closing Little detaches delegates and observations",
                controller!.isDisposed && (controller as? WebController)?.observers.isEmpty == true
                    && (controller as? WebController)?.web.navigationDelegate == nil
                    && (controller as? WebController)?.web.uiDelegate == nil)
            controller?.dispose()
            check("Disposal is idempotent and clears store ownership", controller?.store == nil)
            child = nil
            controller = nil
            let references = closedLittleProbe(store: store, delegate: delegate)
            _ = await IntegrationRunner.waitFor { references.0.value == nil && references.1.value == nil }
            check("Closed Little window is deallocated", references.0.value == nil)
            check("Closed Little web controller is deallocated", references.1.value == nil)

            for _ in 0..<12 {
                autoreleasepool {
                    let window = delegate.littleWindows.open(store: store)
                    window.close()
                }
            }
            check(
                "Repeated Little open/close leaves no retained sessions",
                delegate.littleWindows.windows.isEmpty)
            store.showPeek(URLRequest(url: URL(string: "about:blank")!), profileID: profileA)
            store.change { $0.switchSpace($0.spaces.first { $0.profileID == profileB }!.id) }
            store.promotePeek()
            check(
                "Peek promotion preserves its originating profile",
                store.peek == nil && store.state.selectedTab?.profileID == profileA)

            let ids = (0..<14).map { index in
                store.state.open(
                    URL(string: "https://runtime.example.test/\(index)")!,
                    now: Date(timeIntervalSince1970: Double(index)))
            }
            let groupID = UUID()
            let dictionary: [String: Any] = [
                "id": groupID.uuidString, "arcID": "runtime-group",
                "spaceID": store.state.currentSpaceID.uuidString,
                "profileID": profileA.uuidString, "location": "pinned", "sortIndex": 0,
                "tabIDs": ids.prefix(3).map(\.uuidString), "horizontal": true,
                "widthFactors": [1.0, 1.0, 1.0],
            ]
            let group = try JSONDecoder().decode(
                BrowserSplitGroup.self, from: JSONSerialization.data(withJSONObject: dictionary))
            for id in ids.prefix(3) {
                if let index = store.state.tabs.firstIndex(where: { $0.id == id }) {
                    store.state.tabs[index].splitGroupID = groupID
                    store.state.tabs[index].location = .pinned
                }
            }
            store.state.splitGroups = [group]
            store.state.select(groupID)
            let defaultDirection = store.state.splitVertical
            let rotated = activate(.toggleSplitOrientation, in: openPageMenu(in: delegate.window))
            check(
                "The page menu rotates the active three-pane group and preserves its widths and the default layout",
                rotated && store.state.activeSplitGroup?.horizontal == false
                    && store.state.splitVertical == defaultDirection
                    && store.state.activeSplitGroup?.widthFactors == group.widthFactors)
            let original = Dictionary(
                uniqueKeysWithValues: ids.map { ($0, store.controller(store.state.tab($0)!)) })
            store.trimControllers()
            check(
                "Cache retains the same controller for every visible split pane",
                ids.prefix(3).allSatisfy {
                    store.controller(store.state.tab($0)!) === original[$0]
                        && original[$0]?.isDisposed == false
                })
            check(
                "Evicted warm controllers are explicitly disposed", original.values.contains { $0.isDisposed }
            )
            check(
                "Visible panes use the correct profile after eviction",
                ids.prefix(3).allSatisfy { original[$0]?.profileID == profileA })
            _ = store.sidebarEntries()
            let inserted = store.open("https://runtime.example.test/index-update")!
            store.change { state in
                state.setLocation(inserted, .pinned)
                state.renameTab(inserted, title: "New indexed title")
            }
            check(
                "Identity cache invalidates after a state mutation",
                store.tab(inserted)?.title == "New indexed title")
            check(
                "Sidebar cache invalidates after a state mutation",
                store.sidebarEntries().contains { $0.id == inserted })
            check(
                "Context command targets its captured tab",
                store.perform(.favoriteTab, target: inserted) && store.tab(inserted)?.location == .favorite)
            store.select(ids[4])
            check(
                "Change Icon is scoped to existing pinned tabs and Favorites",
                !store.canPerform(.changeTabIcon) && !store.perform(.changeTabIcon, target: UUID())
                    && store.canPerform(.changeTabIcon, target: inserted))
            check(
                "Choosing a symbol in the sheet edits only the right-clicked item",
                await chooseIcon("星标", for: inserted, store: store, window: delegate.window)
                    && store.tab(inserted)?.arcIcon == .object(["symbol": .string("star")])
                    && store.selectedTab?.id == ids[4] && store.selectedTab?.arcIcon == nil)
            check(
                "Cancelling the image file picker preserves the original icon",
                await cancelImageFilePicker(for: inserted, store: store, window: delegate.window)
                    && store.tab(inserted)?.arcIcon == .object(["symbol": .string("star")]))
            check(
                "Cancelling a preset preview leaves the stored icon unchanged",
                await chooseIcon("爱心", for: inserted, store: store, window: delegate.window, cancel: true)
                    && store.tab(inserted)?.arcIcon == .object(["symbol": .string("star")]))
            checks += try await checkImageIcon(for: inserted, store: store)
            check(
                "Reset in the icon sheet restores the site's default icon",
                await chooseIcon("恢复默认图标", for: inserted, store: store, window: delegate.window)
                    && store.tab(inserted)?.arcIcon == nil)
            check(
                "Choosing a solid square in the sheet applies a flat tile to the right-clicked tab",
                await chooseIcon("红色方块", for: inserted, store: store, window: delegate.window)
                    && store.tab(inserted)?.arcIcon == SolidIcon.icon("FF3B30")
                    && store.selectedTab?.id == ids[4] && store.selectedTab?.arcIcon == nil)
            let typed = await typeIcon("#1A2B3C", for: inserted, store: store, window: delegate.window)
            checks.append(
                .init(
                    name: "A color typed into the icon sheet becomes a flat tile",
                    passed: typed.applied && store.tab(inserted)?.arcIcon == SolidIcon.icon("1A2B3C"),
                    expected: "#1A2B3C", observed: typed.trace))
            checks += try await checkSolidIcon(for: inserted, store: store, window: delegate.window)
            check(
                "Reset in the icon sheet replaces a solid tile with the site's default icon",
                await chooseIcon("恢复默认图标", for: inserted, store: store, window: delegate.window)
                    && store.tab(inserted)?.arcIcon == nil)
            let parsed = [
                SidebarIconPicker.icon(from: "abc"), SidebarIconPicker.icon(from: "#abc"),
                SidebarIconPicker.icon(from: "#f68"), SidebarIconPicker.icon(from: "1a2b3c"),
            ]
            checks.append(
                .init(
                    name: "Icon input tells a color from a symbol: `abc` stays a symbol and `#abc` is a flat tile",
                    passed: parsed[0] == .object(["symbol": .string("abc")]) && parsed[1] == SolidIcon.icon("AABBCC")
                        && parsed[2] == SolidIcon.icon("FF6688") && parsed[3] == SolidIcon.icon("1A2B3C"),
                    expected: "symbol abc, #AABBCC, #FF6688, #1A2B3C",
                    observed: parsed.map { String(describing: $0) }.joined(separator: " ")))
            check(
                "Custom icon input preserves a full emoji and resolves supported symbol aliases",
                SidebarIconPicker.icon(from: "👩🏽‍💻") == .object(["emoji_v2": .string("👩🏽‍💻")])
                    && SidebarIconPicker.icon(from: "code") == .object(["symbol": .string("curlybraces")])
                    && SidebarIconPicker.icon(from: "no such symbol") == nil)
            let preserved = store.visibleTabs.filter { $0.location != .today }.map(\.id)
            store.perform(.clearToday)
            check(
                "Bulk clear preserves pinned and Favorite items",
                preserved.allSatisfy { store.tab($0) != nil })
            check(
                "Bulk clear removes all current Today tabs",
                !store.visibleTabs.contains { $0.location == .today })
            let earlier = store.state.archive
            let batchProfile = store.state.currentSpace.profileID
            let inactive = Date().addingTimeInterval(-36 * 3600)
            let batch = (0..<1001).map { n in
                BrowserTab(
                    spaceID: store.state.currentSpaceID,
                    profileID: batchProfile, title: "batch-\(n)", url: "about:blank", now: inactive)
            }
            store.change {
                $0.setArchiveAfterHours(0, for: batchProfile)
                $0.tabs += batch
            }
            let beforeSweep = store.state
            let batchIDs = Set(batch.map(\.id))
            store.applyArchiveInterval(12, profileID: batchProfile, now: Date())
            let backups = store.repository.file.deletingLastPathComponent().appendingPathComponent("Backups")
            let snapshot = try FileManager.default.contentsOfDirectory(
                at: backups, includingPropertiesForKeys: nil
            )
            .first { $0.lastPathComponent.hasPrefix("before-archive-rollover-") }
            let recovered = try snapshot.flatMap { try StateRepository(file: $0).load() }
            check(
                "Archive overflow keeps the full new batch and backs up displaced history",
                !earlier.isEmpty && Set(store.state.archive.map(\.tab.id)) == batchIDs
                    && recovered == beforeSweep)
            let otherProfile = batchProfile == profileA ? profileB : profileA
            store.applyArchiveInterval(168, profileID: otherProfile)
            let extra = BrowserTab(
                spaceID: store.state.currentSpaceID, profileID: batchProfile,
                title: "Closed after the batch", url: "about:blank")
            store.change { $0.tabs.append(extra) }
            store.close(extra.id)
            check(
                "A later close keeps all entries covered by the Profile's pending undo",
                batchIDs.isSubset(of: Set(store.state.archive.map(\.tab.id)))
                    && store.archiveUndos[batchProfile]?.count == 1001)
            guard let one = store.state.archive.first(where: { batchIDs.contains($0.tab.id) }) else {
                throw StateError.invalid("Missing batch fixture")
            }
            var reopened: UUID?
            store.change { reopened = $0.restore(one.id) }
            store.undoArchiveInterval(for: batchProfile)
            let live = Set(store.state.tabs.map(\.id))
            let history = Set(store.state.archive.map(\.id))
            check(
                "Undo after rollover restores the remaining 1000 original tabs and preserves later actions",
                live.intersection(batchIDs) == batchIDs.subtracting([one.tab.id])
                    && reopened.map(live.contains) == true && Set(earlier.map(\.id)).isSubset(of: history)
                    && store.state.archive.contains { $0.tab.id == extra.id }
                    && store.state.archiveAfterHours(for: batchProfile) == 0
                    && store.archiveUndos[batchProfile] == nil)
            await checkMigratedRuntime(store: store, delegate: delegate, check: check)
            let orphan = store.makeTransientController(profileID: profileA)
            store.dispose()
            check("Store disposal includes transient renderers", orphan.isDisposed)
            check("Store disposal includes every cached renderer", original.values.allSatisfy(\.isDisposed))
            check("Final snapshot flush completes before disk reload", await store.saveNow())
            check("Runtime changes survive disk reload", try store.repository.load() == store.state)
            if let option = CommandLine.arguments.firstIndex(of: "--icloud-passwords-xpi") {
                guard #available(macOS 15.4, *), CommandLine.arguments.indices.contains(option + 1) else {
                    throw StateError.invalid("Checking the iCloud extension requires macOS 15.4+ and an XPI")
                }
                let archive = URL(fileURLWithPath: CommandLine.arguments[option + 1])
                checks.append(contentsOf: try await checkPasswordExtension(at: archive))
            }
        } catch {
            check("Runtime check exception: \(error.localizedDescription)", false)
        }
        await finish()
    }
}

/// Serves the two fixture pages used by the migrated-runtime checks. It records the path of each
/// request so a content rule can be seen to stop one of them.
final class GapProbeServer: @unchecked Sendable {
    private let lock = NSLock()
    private var paths: [String] = []
    private var dropConnections = false
    var offline: Bool {
        get { lock.withLock { dropConnections } }
        set { lock.withLock { dropConnections = newValue } }
    }
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "arc-replica.gap-probe")
    private static let gif = Data(
        base64Encoded: "R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7")!

    func start() throws -> Int {
        let listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { [weak self] connection in
            connection.start(queue: self?.queue ?? .global())
            self?.receive(connection, buffer: Data())
        }
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { state in
            if case .ready = state { ready.signal() }
            if case .failed = state { ready.signal() }
        }
        listener.start(queue: queue)
        ready.wait()
        guard let port = listener.port?.rawValue, port != 0 else {
            listener.cancel()
            throw StateError.invalid("Local probe page did not open a port")
        }
        self.listener = listener
        return Int(port)
    }

    func seen(_ path: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return paths.contains(path)
    }

    func recordedPaths() -> [String] {
        lock.lock()
        defer { lock.unlock() }
        return paths
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func receive(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
            [weak self] data, _, done, error in
            guard let self else {
                connection.cancel()
                return
            }
            var next = buffer
            if let data { next.append(data) }
            if let marker = next.range(of: Data("\r\n\r\n".utf8)) {
                let header = next.subdata(in: next.startIndex..<marker.lowerBound)
                let body = next[marker.upperBound...]
                if header.starts(with: Data("POST /curl/".utf8)), let length = String(decoding: header, as: UTF8.self)
                    .components(separatedBy: "\r\n").first(where: { $0.lowercased().hasPrefix("content-length:") })
                    .flatMap({ Int($0.dropFirst("content-length:".count).trimmingCharacters(in: .whitespaces)) }),
                    length > body.count, length <= 65_536, !done, error == nil
                {
                    self.receive(connection, buffer: next)
                    return
                }
                self.respond(connection, header: header, requestBody: body)
                return
            }
            if done || error != nil {
                connection.cancel()
                return
            }
            self.receive(connection, buffer: next)
        }
    }

    private func respond(_ connection: NWConnection, header: Data, requestBody: Data) {
        let text = String(data: header, encoding: .utf8) ?? ""
        let request = text.split(separator: "\r\n").first.map(String.init) ?? ""
        let path =
            request.split(separator: " ").dropFirst().first.map { String($0).split(separator: "?").first }
            .flatMap { $0.map(String.init) } ?? "/"
        lock.lock()
        paths.append(path)
        lock.unlock()
        if offline {
            connection.cancel()
            return
        }
        let body: Data
        let type: String
        var status = "200 OK"
        var extra = ""
        if path == "/space-cookie" {
            let signedIn = text.components(separatedBy: "\r\n").contains { $0.lowercased() == "cookie: account=a" }
            body = Data((signedIn ? "a" : "none").utf8)
            type = "text/html"
        } else if path == "/space-login" {
            extra = "Set-Cookie: account=a; Path=/; HttpOnly; SameSite=Lax\r\n"
            body = Data("logged-in".utf8)
            type = "text/html"
        } else if path.hasPrefix("/curl/") {
            let reply = Self.automationReply(path: path, header: text, body: requestBody)
            body = Data(reply.body.utf8)
            type = "text/html; charset=utf-8"
            status = reply.status
            extra = reply.headers
        } else if path == "/pixel.gif" || path == "/tracker.gif" {
            body = Self.gif
            type = "image/gif"
        } else if path == "/private-file" {
            body = Data("private fixture".utf8)
            type = "application/octet-stream"
        } else if path == "/private.html" {
            body = Data(Self.privatePage.utf8)
            type = "text/html; charset=utf-8"
        } else {
            body = Data(Self.page.utf8)
            type = "text/html; charset=utf-8"
        }
        var payload = Data(
            "HTTP/1.1 \(status)\r\n\(extra)Content-Type: \(type)\r\nContent-Length: \(body.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
                .utf8)
        payload.append(body)
        if path == "/curl/slow" {
            let delayed = payload
            queue.asyncAfter(deadline: .now() + 4) {
                connection.send(content: delayed, completion: .contentProcessed { _ in connection.cancel() })
            }
        } else {
            connection.send(content: payload, completion: .contentProcessed { _ in connection.cancel() })
        }
    }

    private static let page = """
        <!doctype html><html><head><title>gap-probe</title></head>
        <body style="margin:0;background:#e10600">
        <div style="position:fixed;left:10%;top:10%;width:20%;height:20%;background:#0000ff"></div>
        <img src="/pixel.gif" width="1" height="1">
        <img src="/tracker.gif?source=https://www.google-analytics.com/collect" width="1" height="1">
        <a id="download" download="private-fixture.bin" href="/private-file">Download</a>
        </body></html>
        """

    private static let privatePage = """
        <!doctype html><html><head><title>private-probe</title></head>
        <body>
        <script>document.cookie = "secret=yes; path=/";</script>
        <a id="child" target="_blank" href="/child">Open child</a>
        <form><input id="user" name="username"><input id="pass" type="password"></form>
        </body></html>
        """
}

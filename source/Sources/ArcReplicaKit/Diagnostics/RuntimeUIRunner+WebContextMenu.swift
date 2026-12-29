import AppKit
import ArcReplicaCore
import WebKit

extension RuntimeUIRunner {
    /// Exercise the real WebKit menu, then empty it before AppKit can display it.
    private final class MenuProbe: PageWebView {
        var inspectMenu: ((NSMenu) -> Void)?

        override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
            super.willOpenMenu(menu, with: event)
            inspectMenu?(menu)
            menu.removeAllItems()
        }
    }

    static func checkWebContextMenu(window: NSWindow, check: (String, Bool) -> Void) async throws {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let page = MenuProbe(frame: NSRect(x: 0, y: 0, width: 500, height: 200), configuration: configuration)
        window.contentView?.addSubview(page)
        defer { page.removeFromSuperview() }
        window.makeFirstResponder(page)

        // Capture the page's copy event without writing to the user's clipboard.
        _ = page.loadHTMLString("""
            <a href="https://example.invalid/destination">prefix 选中部分 suffix</a>
            <script>
            document.addEventListener('copy', event => {
                event.preventDefault();
                window.copied = getSelection().toString();
            });
            const text = document.links[0].firstChild;
            getSelection().setBaseAndExtent(text, 7, text, 11);
            </script>
            """, baseURL: nil)
        // The DOM selection can precede WebKit's editor-state update in the UI process.
        guard await IntegrationRunner.waitFor({
            !page.isLoading && page.validRequestor(forSendType: .rtf, returnType: nil) as? NSView === page
        }),
            let xy = try await page.evaluateJavaScript("""
                (() => {
                    const r = getSelection().getRangeAt(0).getBoundingClientRect();
                    return [r.x + r.width / 2, r.y + r.height / 2];
                })()
                """) as? [Double], xy.count == 2
        else { throw StateError.invalid("Missing link selection") }

        var adjacent = false
        var unique = false
        var rows: [String] = []
        page.inspectMenu = { [unowned page] menu in
            rows = menu.items.map { $0.identifier?.rawValue ?? $0.title }
            guard let link = menu.items.firstIndex(where: { $0.identifier?.rawValue == "WKMenuItemIdentifierCopyLink" }),
                link > 0, let item = menu.item(at: link - 1)
            else { return }
            adjacent = item.title == "复制" && item.action == #selector(NSText.copy(_:)) && item.target === page
                && item.isEnabled && item.view == nil
            WebContextMenuChrome.addSelectionCopy(to: menu, for: page)
            unique = menu.items.filter { $0.action == #selector(NSText.copy(_:)) }.count == 1
            if adjacent { menu.performActionForItem(at: link - 1) }
        }
        let point = page.convert(NSPoint(x: xy[0], y: xy[1]), to: nil)
        guard let down = IntegrationRunner.mouseEvent(.rightMouseDown, at: point, in: window),
            let up = IntegrationRunner.mouseEvent(.rightMouseUp, at: point, in: window)
        else { throw StateError.invalid("Missing context menu event") }
        page.rightMouseDown(with: down)
        page.rightMouseUp(with: up)
        let copied = await IntegrationRunner.waitForDocument("window.copied === '选中部分'", in: page)
        if !adjacent || !copied { print("Link menu at", point, rows) }
        check("The link menu keeps Copy Link and offers one ordinary Copy row above it", adjacent && unique)
        check("Copy dispatches to the clicked page with only the selected part of the link", copied)

        let menu = NSMenu()
        let link = menu.addItem(withTitle: "Copy Link", action: nil, keyEquivalent: "")
        link.identifier = NSUserInterfaceItemIdentifier("WKMenuItemIdentifierCopyLink")
        let native = menu.addItem(withTitle: "Copy", action: nil, keyEquivalent: "")
        native.identifier = NSUserInterfaceItemIdentifier("WKMenuItemIdentifierCopy")
        WebContextMenuChrome.addSelectionCopy(to: menu, for: page)
        check("An existing WebKit Copy row is preserved without duplication", menu.items == [link, native])
        menu.removeItem(native)
        _ = try await page.evaluateJavaScript("getSelection().removeAllRanges()")
        let cleared = await IntegrationRunner.waitFor {
            page.validRequestor(forSendType: .rtf, returnType: nil) == nil
        }
        WebContextMenuChrome.addSelectionCopy(to: menu, for: page)
        check("A link menu without a selection stays unchanged", cleared && menu.items == [link])
        check("The menu check stays in a hidden, nonpersistent page",
            !window.isVisible && !page.configuration.websiteDataStore.isPersistent)
    }

    // WebKit normally brings the inspected window to the front on show.
    private final class InspectorTestWindow: NSWindow {
        override func makeKeyAndOrderFront(_ sender: Any?) {}
        override func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {}
    }

    static func checkInspectorDock(store: BrowserStore, check: (String, Bool) -> Void) async throws {
        // Start at the bottom in this process only. Attaching from a saved side
        // position would otherwise rewrite the user's WebKit preference.
        let defaults = UserDefaults.standard
        let arguments = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var fixture = arguments
        fixture["__WebInspectorPageGroupLevel1__.WebKit2InspectorAttachmentSide"] = 0
        defaults.setVolatileDomain(fixture, forName: UserDefaults.argumentDomain)
        defer { defaults.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain) }

        guard let id = store.open("about:blank"), let tab = store.tab(id),
            let controller = store.controller(tab) as? WebController
        else { throw StateError.invalid("Missing test tab") }
        let window = InspectorTestWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1140, height: 780),
            styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        let host = WebPageHost(frame: NSRect(x: 20, y: 20, width: 1100, height: 740))
        window.contentView?.addSubview(host)
        host.display(controller)
        defer {
            controller.dispose()
            host.removeFromSuperview()
        }
        let web = controller.web
        _ = web.loadHTMLString("<title>Inspector fixture</title>", baseURL: nil)
        guard await IntegrationRunner.waitFor({ web.title == "Inspector fixture" && !web.isLoading }),
            !web.configuration.websiteDataStore.isPersistent,
            let surface = web.superview as? PageSurfaceView, let inspector = WebInspector(for: web),
            let backend = web.value(forKey: "_inspector") as? NSObject,
            ["connect", "isConnected", "attach"].allSatisfy({ backend.responds(to: NSSelectorFromString($0)) })
        else { throw StateError.invalid("Missing inspector fixture") }

        // Connect and attach before showing so WebKit never opens a detached window.
        _ = backend.perform(NSSelectorFromString("connect"))
        defer {
            if backend.value(forKey: "isConnected") as? Bool == true {
                _ = backend.perform(NSSelectorFromString("close"))
            }
        }
        guard await IntegrationRunner.waitFor({ backend.value(forKey: "isConnected") as? Bool == true })
        else { throw StateError.invalid("Inspector not connected") }
        _ = backend.perform(NSSelectorFromString("attach"))
        guard let dock = surface.dockedInspector else { throw StateError.invalid("Inspector did not attach") }
        inspector.toggle()

        // Window coordinates always increase upwards, independent of the host's orientation.
        func isBelowPage() -> Bool {
            let pane = host.convert(host.bounds, to: nil)
            let page = web.convert(web.bounds, to: nil)
            let panel = dock.convert(dock.bounds, to: nil)
            return !panel.isEmpty && !page.isEmpty && panel.width == pane.width && page.width == pane.width
                && panel.maxY == page.minY && panel.union(page) == pane
        }
        check("Web Inspector docks below the page in the hidden pane", await IntegrationRunner.waitFor {
            inspector.isVisible && !window.isVisible && isBelowPage()
        })
        host.setFrameSize(NSSize(width: 960, height: 620))
        controller.notePagePresented()
        host.layoutSubtreeIfNeeded()
        check("Resizing the pane keeps the inspector at its bottom edge", await IntegrationRunner.waitFor(isBelowPage))
        inspector.toggle()
        check("Closing the inspector restores the full page", await IntegrationRunner.waitFor {
            !inspector.isVisible && surface.dockedInspector == nil && web.frame == surface.bounds
        })
    }
}

import AppKit
import ArcReplicaCore
import SwiftUI
import WebKit

extension RuntimeUIRunner {
    static func checkLittleArc(
        store: BrowserStore, delegate: AppDelegate, output: URL, record: (ArcVerificationCheck) -> Void
    ) async throws {
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        func snapshot(_ view: NSView, _ filename: String, height: CGFloat? = nil) throws {
            view.layoutSubtreeIfNeeded()
            var region = view.bounds
            if let height { region = region.divided(atDistance: height, from: view.isFlipped ? .minYEdge : .maxYEdge).slice }
            guard let bitmap = view.bitmapImageRepForCachingDisplay(in: region) else {
                throw StateError.invalid("Little Arc could not render \(filename)")
            }
            view.cacheDisplay(in: region, to: bitmap)
            let data = bitmap.representation(using: .png, properties: [:])
            try data?.write(to: output.deletingLastPathComponent().appendingPathComponent(filename))
            var item = ArcVerificationCheck(name: "Rendered \(filename) off screen", passed: data != nil)
            item.artifacts = data == nil ? [] : [filename]
            record(item)
        }
        let server = GapProbeServer()
        let base = "http://127.0.0.1:\(try server.start())"
        defer { server.stop() }
        let windows = delegate.littleWindows
        defer { windows.closeAll() }
        let source = store.state.currentSpace
        let shortcut = BrowserCommands.definition(.littleArc).effectiveShortcut(in: store.state)
        check("Default hotkey resolves through the active keyboard layout",
              shortcut.display == "⌥⌘N" && LittleArcHotKey.keyCode(for: shortcut) != nil
                && LittleArcHotKey.keyCode(for: BrowserShortcut(key: "n", modifiers: [])) == nil)
        // Exercise registration and removal without sending keystrokes or taking over the user's ⌥⌘N.
        let hotKey = LittleArcHotKey()
        let probe = BrowserShortcut(key: "9", modifiers: [.command, .control, .option, .shift])
        let registered = hotKey.configure(probe) == nil
        hotKey.unregister()
        let registeredAgain = hotKey.configure(probe) == nil
        hotKey.unregister()
        check("Carbon can register and release a custom Little Arc shortcut", registered && registeredAgain)
        guard let root = delegate.window.contentView,
            let target = store.state.spaces.first(where: { $0.id != source.id }) else {
            throw StateError.invalid("Missing Little Arc workspace")
        }
        let settings = LittleArcSettings(store: store)
        let form = NSHostingView(rootView: Form { settings }.formStyle(.grouped))
        form.frame = NSRect(x: 0, y: 0, width: 630, height: 345)
        root.addSubview(form)
        form.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(300))
        try snapshot(form, "settings.png")
        // Hidden SwiftUI windows do not publish AX children. Exercise the rendered form's bindings.
        check("Settings resolve all four values from the active session", settings.globalShortcut.wrappedValue
              && settings.modifierClick.wrappedValue && !settings.externalLinks.wrappedValue
              && settings.archiveInterval.wrappedValue == .sixHours)
        settings.externalLinks.wrappedValue = true
        check("External links switch takes effect immediately", store.state.opensExternalLinksInLittleArc)
        store.undoSettingsChange()
        check("Undo restores the inherited default", store.state.littleArcExternalLinks == nil)
        form.removeFromSuperview()

        settings.globalShortcut.wrappedValue = false
        _ = store.perform(.littleArc)
        check("The app command opens a hidden blank window even without the global binding",
              windows.windows.count == 1 && windows.windows.first?.isVisible == false)
        windows.closeAll()
        check("Closing an empty window adds no archive entry", store.state.archive.isEmpty)
        let url = URL(string: base + "/space-cookie")!
        delegate.application(NSApp, open: [url])
        guard let tab = store.state.selectedTab, let page = store.controller(tab) as? WebController else {
            throw StateError.invalid("Missing normal external tab")
        }
        check("Disabled external routing selects a workspace tab", tab.url == url.absoluteString && windows.windows.isEmpty)
        settings.externalLinks.wrappedValue = true
        delegate.application(NSApp, open: [url, URL(string: "file:///invalid")!])
        guard let first = windows.session(for: windows.windows.first),
            let web = first.controller as? WebController, let content = first.window.contentView,
            await IntegrationRunner.waitFor({ web.url == url && !web.loading && !web.web.isLoading })
        else { throw StateError.invalid("Little Arc did not load its external link") }
        check("An external open bypasses an existing tab without changing selection",
              windows.windows.count == 1 && store.state.selectedTab?.id == tab.id && store.state.tabs.count == 1
                && !first.window.isVisible && web.websiteSpace == source.id && web.profileID == source.profileID
                && web.web.configuration.websiteDataStore === page.web.configuration.websiteDataStore)
        let pageText = try await web.web.evaluateJavaScript("document.body.textContent.trim()") as? String
        check("The isolated view renders the loopback document", pageText == "none" && web.web.window === first.window)
        try snapshot(content, "toolbar.png", height: 42)
        let archiveCount = store.state.archive.count
        let secondURL = URL(string: base + "/space-login")!
        let request = URLRequest(url: secondURL)
        let gesture: NSEvent.ModifierFlags = [.option, .command]
        check("Other modifiers do not intercept a normal link or Peek", !page.openLittleArcLink(request, modifiers: .command)
              && !page.openLittleArcLink(request, modifiers: gesture.union(.shift)))
        settings.modifierClick.wrappedValue = false
        check("The click switch disables the gesture", !page.openLittleArcLink(request, modifiers: gesture))
        settings.modifierClick.wrappedValue = true
        // Deliver a real link gesture directly to our hidden WKWebView. No system input or active window.
        let host = WebPageHost(frame: root.bounds)
        root.addSubview(host)
        host.display(page)
        defer { host.removeFromSuperview() }
        guard await IntegrationRunner.waitFor({ page.url == url && !page.web.isLoading }) else {
            throw StateError.invalid("Could not mount Little Arc link")
        }
        _ = try await page.web.evaluateJavaScript("""
            document.body.innerHTML = '<a id="little" href="/space-login">Little Arc</a>'
            """)
        func key(_ value: String, code: UInt16, flags: NSEvent.ModifierFlags = .command) -> Bool {
            guard let event = NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 1,
                windowNumber: first.window.windowNumber, context: nil, characters: value,
                charactersIgnoringModifiers: value, isARepeat: false, keyCode: code)
            else { return false }
            return delegate.routeBrowserInput(event) == nil
        }
        let original = first.selected
        _ = try await web.web.evaluateJavaScript("""
            document.title = '阅读清单';
            document.body.innerHTML = '<input id="draft"><a id="more" href="/space-login">More</a>';
            document.querySelector('#draft').value = 'unsaved';
            """)
        try await IntegrationRunner.clickElement("little", in: page, modifiers: gesture)
        guard await IntegrationRunner.waitFor({ first.tabs.count == 2 && first.controller.url == secondURL
                && !first.controller.loading }), let secondPage = first.controller as? WebController
        else { throw StateError.invalid("Modifier-click did not open a second Little Arc tab") }
        let second = first.selected
        check("Option-Command-click appends to the same window without affecting the workspace",
              windows.windows == [first.window] && first.tabs.first === original && second !== original
                && page.url == url && store.state.selectedTab?.id == tab.id && store.peek == nil)
        guard await IntegrationRunner.waitForDocument(
            "document.readyState === 'complete' && document.body.textContent.trim() === 'logged-in'", in: secondPage.web)
        else { throw StateError.invalid("Second tab did not finish loading its fixture") }
        _ = try await secondPage.web.evaluateJavaScript("document.title = '项目文档'")
        let named = await IntegrationRunner.waitFor { second.title == "项目文档" }
        check("Page titles update independently", named && original.title == "阅读清单")
        check("Active page occupies the area below the tab strip",
              secondPage.renderView.bounds.height > 0 && secondPage.renderView.bounds.height <= content.bounds.height - 78)
        try await Task.sleep(for: .milliseconds(180))
        try snapshot(content, "tabs.png", height: 80)
        let reload = firstMatch(in: content) { view -> NavigationHoldButton? in
            guard let button = view as? NavigationHoldButton, button.kind == .reload else { return nil }
            return button
        }
        check("Reload follows the newly selected page after navigation",
              reload?.session === secondPage && reload?.isEnabled == true)
        check("Only the selected tab occupies the visible host",
              secondPage.renderView.superview is WebPageHost && (web.renderView as? PageSurfaceView)?.isParked == true
                && web.web.window === first.window && secondPage.web.window === first.window)
        check("Command-1 picks the first tab in the Little window", key("1", code: 18) && first.selected === original)
        let draft = try await web.web.evaluateJavaScript("document.querySelector('#draft').value") as? String
        check("Tab switches preserve form input, controller identity and page layout",
              draft == "unsaved" && first.controller === web && web.renderView.superview is WebPageHost
                && (web.renderView as? PageSurfaceView)?.isParked == false)
        check("Control-Tab cycles within Little Arc in both directions",
              key("\t", code: 48, flags: .control) && first.selected === second
                && key("\t", code: 48, flags: [.control, .shift]) && first.selected === original)
        check("Command-T creates an independent blank tab without opening the main palette",
              key("t", code: 17) && first.tabs.count == 3 && first.controller.url == nil && store.palette == nil)
        let empty = first.selected
        check("Command-W closes only the selected tab and falls back to its neighbour",
              key("w", code: 13) && empty.controller.isDisposed && first.tabs.count == 2
                && first.selected === second && windows.windows.count == 1 && store.state.archive.count == archiveCount)
        first.select(original)
        first.close(second)
        check("Closing a background tab archives it once and keeps the current page live",
              second.controller.isDisposed && first.selected === original && !web.isDisposed && first.tabs.count == 1
                && store.state.archive.count == archiveCount + 1 && store.state.archive.first?.fromLittleArc == true
                && store.state.archive.first?.automatic == false && store.state.archive.first?.tab.url == secondURL.absoluteString)
        _ = try await page.web.evaluateJavaScript("document.getElementById('little').target = '_blank'")
        try await IntegrationRunner.clickElement("little", in: page, modifiers: gesture)
        guard await IntegrationRunner.waitFor({ first.tabs.count == 2 && first.controller.url == secondURL
                && !first.controller.loading })
        else { throw StateError.invalid("New-window gesture did not navigate") }
        check("Promoting one target-blank tab leaves the other Little Arc tab in place",
              windows.windows.count == 1 && store.state.tabs.count == 1 && first.promote(to: target.id)
                && first.selected === original && first.tabs.count == 1 && first.controller === web)
        check("Command-O on the final tab reuses the workspace tab and closes the window",
              key("o", code: 31) && store.state.selectedTab?.id == tab.id && windows.windows.isEmpty
                && store.state.archive.count == archiveCount + 1)
        let later = Date().addingTimeInterval(7 * 3600)
        let child = windows.open(store: store, url: url, websiteSpace: source.id)
        let privateWindow = windows.open(store: store, url: secondURL, privateSession: true)
        guard let normal = windows.session(for: child), let secret = windows.controller(for: privateWindow) as? WebController,
            await IntegrationRunner.waitFor({ normal.controller.url == url && !normal.controller.loading
                && secret.url == secondURL && !secret.loading })
        else { throw StateError.invalid("Missing archive fixtures") }
        check("Private links cannot escape through modifier-click", !secret.openLittleArcLink(request, modifiers: gesture))
        settings.archiveInterval.wrappedValue = .never
        windows.archiveIdle(now: later)
        check("Never disables expiry", windows.windows.count == 2)
        settings.archiveInterval.wrappedValue = .sixHours
        windows.archiveIdle(now: normal.selected.lastActive.addingTimeInterval(6 * 3600 - 1))
        check("Windows survive until the configured deadline", windows.windows.count == 2)
        store.archiveIdleLittleArcs?(later)
        check("Only normal Little Arc windows expire via the shared timer",
              windows.windows == [privateWindow] && store.state.archive.first?.automatic == true
                && store.state.archive.first?.tab.spaceID == source.id && store.state.archive.first?.fromLittleArc == true)
        privateWindow.close()
        let disk = try await store.saveNow() ? store.repository.load() : nil
        check("Private windows leave no archive and Little Arc preferences persist",
              disk?.archive.count == archiveCount + 2 && disk?.archive.first?.fromLittleArc == true
                && disk?.littleArcArchiveInterval == .sixHours && disk?.littleArcGlobalShortcut == false
                && disk?.littleArcModifierClick == true && disk?.littleArcExternalLinks == true)
        if let archived = store.state.archive.first {
            store.change { $0.switchSpace(target.id); $0.restore(archived.id) }
            check("Restore returns to the source Space", store.state.currentSpaceID == source.id
                  && store.state.selectedTab?.url == url.absoluteString)
        }
        let last = windows.open(store: store, url: secondURL)
        guard let transfer = windows.session(for: last),
            await IntegrationRunner.waitFor({ transfer.controller.url == secondURL && !transfer.controller.loading })
        else { throw StateError.invalid("Missing promotion fixture") }
        store.change { $0.routingRules = [RoutingRule(hostSuffix: "127.0.0.1", spaceID: source.id, opensInLittleArc: true)] }
        check("Explicit destination wins over Little Arc routing", transfer.promote(to: target.id)
              && store.state.currentSpaceID == target.id && store.state.selectedTab?.url == secondURL.absoluteString
              && windows.windows.isEmpty && !delegate.window.isVisible)

        let cross = windows.open(store: store, url: url)
        guard let sending = windows.session(for: cross),
            await IntegrationRunner.waitFor({ sending.controller.url == url && !sending.controller.loading })
        else { throw StateError.invalid("Missing cross-Profile window") }
        store.change {
            let profile = $0.addProfile(name: "Other")
            $0.addSpace(title: "Other", profileID: profile)
        }
        guard let other = store.state.spaces.first(where: { $0.profileID != source.profileID }),
            sending.promote(to: other.id), let receiving = store.cachedActiveController as? WebController
        else { throw StateError.invalid("Missing cross-Profile destination") }
        check("Cross-Profile promotion transfers the address without sharing a data store",
              receiving.profileID == other.profileID && receiving.web.configuration.websiteDataStore
                !== page.web.configuration.websiteDataStore && store.state.selectedTab?.url == url.absoluteString)

        try await checkLittleTabBatch(
            store: store, delegate: delegate, base: base, record: record, snapshot: snapshot)
        let webTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        let schemes = webTypes.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        check("The packaged browser handles both web schemes", Set(schemes).isSuperset(of: ["http", "https"]))
        let folder = output.deletingLastPathComponent()
        let html = folder.appendingPathComponent("Local page.HTM")
        let xhtml = folder.appendingPathComponent("Local page.xhtml")
        let text = folder.appendingPathComponent("notes.txt")
        for file in [html, xhtml, text] { try Data("Local fixture".utf8).write(to: file) }
        let before = store.state.tabs.count
        delegate.application(NSApp, open: [html, xhtml, text, folder.appendingPathComponent("absent.html"),
                                            URL(string: "file://remote.invalid/page.html")!, URL(string: "about:blank")!])
        check("Finder opens only declared local web documents even with Little Arc enabled",
              store.state.tabs.count == before + 2 && store.state.tabs.contains { $0.url == html.absoluteString }
                && store.state.selectedTab?.url == xhtml.absoluteString && windows.windows.isEmpty)
        let pending = windows.open(store: store, url: url, profileID: source.profileID, websiteSpace: source.id)
        let firstQuitTab = windows.session(for: pending)?.selected
        _ = windows.open(store: store, url: secondURL, profileID: other.profileID, websiteSpace: other.id)
        let secretPending = windows.open(store: store, url: url, privateSession: true)
        guard await IntegrationRunner.waitFor({ windows.controller(for: pending)?.url == secondURL
                && windows.controller(for: secretPending)?.url == url })
        else { throw StateError.invalid("Quit fixture did not load") }
        let otherQuitTab = windows.session(for: pending)?.selected
        check("Separate Profiles share the tab strip but not the website data store",
              windows.windows.count == 2 && windows.session(for: pending)?.tabs.count == 2
                && firstQuitTab?.source == source.id && otherQuitTab?.source == other.id
                && (firstQuitTab?.controller as? WebController)?.web.configuration.websiteDataStore
                    !== (otherQuitTab?.controller as? WebController)?.web.configuration.websiteDataStore)
        let count = store.state.archive.count
        let saved = await withCheckedContinuation { continuation in
            store.prepareForTermination(littleArcs: windows.tabsForQuit) { continuation.resume(returning: $0) }
        }
        let snapshot = try store.repository.load()
        check("Quit persists only open non-private pages without mutating the live archive",
              saved && snapshot?.archive.count == count + 2
                && snapshot?.archive.prefix(2).allSatisfy { $0.fromLittleArc == true } == true
                && snapshot?.archive.first?.tab.url == secondURL.absoluteString && store.state.archive.count == count)
        store.cancelTermination()
    }

    private static func checkLittleTabBatch(
        store: BrowserStore, delegate: AppDelegate, base: String, record: (ArcVerificationCheck) -> Void,
        snapshot: (NSView, String, CGFloat?) throws -> Void
    ) async throws {
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        let windows = delegate.littleWindows
        let urls = ["reading", "notes", "reference"].map { URL(string: "\(base)/\($0)")! }
        let count = store.state.archive.count
        let workspace = store.state.selectedTab?.id
        delegate.application(NSApp, open: urls)
        guard let session = windows.session(for: windows.windows.first),
            await IntegrationRunner.waitFor({ session.tabs.count == 3 && session.tabs.allSatisfy {
                $0.controller.url != nil && !$0.controller.loading
            } })
        else { throw StateError.invalid("External batch failed to populate the Little Arc tab strip") }
        check("A batch preserves URL order and selects the last page in one window",
              windows.windows.count == 1 && session.tabs.map(\.controller.url) == urls
                && session.controller.url == urls.last && store.state.selectedTab?.id == workspace)
        let first = session.tabs[0]
        let selected = session.selected
        first.lastActive = Date().addingTimeInterval(-7 * 3600)
        windows.archiveIdle(now: Date())
        check("Idle expiry removes only the due tab in a shared window",
              session.tabs.count == 2 && first.controller.isDisposed && session.selected === selected
                && store.state.archive.first?.tab.url == urls[0].absoluteString
                && store.state.archive.first?.automatic == true)
        guard let opener = session.controller as? WebController else {
            throw StateError.invalid("Missing Little Arc popup opener")
        }
        guard await IntegrationRunner.waitForDocument("document.title === 'gap-probe'", in: opener.web)
        else { throw StateError.invalid("Batch tab did not load its document") }
        _ = try await opener.web.evaluateJavaScript("""
            document.body.innerHTML = '<a id="child" target="_blank" href="/space-cookie">Child</a>';
            """)
        try await IntegrationRunner.clickElement("child", in: opener)
        guard await IntegrationRunner.waitFor({ session.tabs.count == 3
                && session.controller.url?.path == "/space-cookie" && !session.controller.loading }),
            let child = session.controller as? WebController
        else { throw StateError.invalid("Little Arc link popup escaped its window") }
        check("An ordinary target-blank link stays in Little Arc with its opener's store",
              child.web.configuration.websiteDataStore === opener.web.configuration.websiteDataStore
                && store.state.selectedTab?.id == workspace && windows.windows.count == 1)
        child.webViewDidClose(child.web)
        check("Closing a related WebKit page leaves the original tab alive",
              child.isDisposed && session.controller === opener && session.tabs.count == 2)
        try await IntegrationRunner.clickElement("child", in: opener, modifiers: .command)
        guard await IntegrationRunner.waitFor({ session.tabs.count == 3 && session.controller.url?.path == "/space-cookie" })
        else { throw StateError.invalid("Command-click did not create a Little Arc tab") }
        check("Command-click stays in the same Little Arc window", windows.windows == [session.window])
        let live = session.tabs
        let prior = session.selected
        session.window.setContentSize(NSSize(width: 560, height: 400))
        for _ in 0..<4 { session.newTab() }
        let blanks = Array(session.tabs.dropFirst(live.count))
        session.selectNumber(1)
        try await Task.sleep(for: .milliseconds(120))
        session.selectNumber(9)
        try await Task.sleep(for: .milliseconds(250))
        if let content = session.window.contentView {
            try snapshot(content, "overflow.png", 80)
        }
        check("A narrow window keeps all seven tabs and Command-9 reaches the last one",
              session.tabs.count == 7 && session.selected === blanks.last && windows.windows.count == 1)
        session.select(prior)
        for blank in blanks { session.close(blank) }
        check("Closing background tabs restores the three live pages without archiving blanks",
              session.selected === prior && session.tabs.map(\.id) == live.map(\.id))
        session.window.close()
        check("Closing the full window disposes and archives all remaining pages exactly once",
              live.allSatisfy { $0.controller.isDisposed } && windows.windows.isEmpty
                && store.state.archive.count == count + 5)
    }
}

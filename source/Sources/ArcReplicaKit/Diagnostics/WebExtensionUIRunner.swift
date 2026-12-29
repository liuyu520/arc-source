import AppKit
import ArcReplicaCore
import WebKit

@MainActor enum WebExtensionUIRunner {
    // Never run this check against normal Profile stores or a remote fixture.
    static var fixture: URL? {
        guard ArcReplicaApplication.argument("--web-extension-test") != nil,
            let value = ArcReplicaApplication.argument("--fixture"), let url = URL(string: value),
            url.scheme == "http", url.host == "127.0.0.1", url.port != nil,
            let statePath = ProcessInfo.processInfo.environment["ARC_REPLICA_STATE"],
            URL(fileURLWithPath: statePath).resolvingSymlinksInPath().path.hasPrefix(
                FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path + "/")
        else { return nil }
        return url
    }

    @available(macOS 15.4, *)
    static func run(store: BrowserStore, window: NSWindow, fixture: URL, output: URL) async {
        var checks: [ArcVerificationCheck] = []
        func check(_ title: String, _ passed: Bool) throws {
            checks.append(.init(name: title, passed: passed))
            if !passed { throw StateError.invalid(title) }
        }
        do {
            let host = store.webExtensions
            let initialSpace = store.state.currentSpaceID
            let profile = store.state.currentSpace.profileID
            if ArcReplicaApplication.argument("--extension-stage") == "restore" {
                guard
                    let enabled = host.items(in: profile).first(where: {
                        $0.name == "WebExtension ZIP fixture"
                    }),
                    let disabled = host.items(in: profile).first(where: {
                        $0.name == "WebExtension CRX fixture"
                    }),
                    let page = store.activeController as? WebController,
                    let scope = host.currentScope(in: profile)
                else { throw StateError.invalid("Restoring installed extension catalog or page failed") }
                let loaded = await IntegrationRunner.waitFor {
                    scope.contexts[enabled.id] != nil && !page.web.isLoading
                }
                try check(
                    "Normal relaunch restores the enabled ZIP and keeps CRX disabled",
                    loaded && !disabled.enabled
                        && scope.contexts[disabled.id] == nil)
                let popup = try await openPopup(enabled.id, scope: scope, window: window)
                try check(
                    "Extension storage and Cookie survive a real app relaunch",
                    try await result(in: popup) == "A|A|A|true|verified|A")
                let accepted =
                    try await popup.callAsyncJavaScript(
                        "return await window.checkFixtureNavigation();",
                        arguments: [:], in: nil, contentWorld: .page) as? Bool
                let destination = fixture.appendingPathComponent("updated")
                let navigated = await IntegrationRunner.waitFor {
                    page.url == destination && !page.web.isLoading
                }
                try check(
                    "tabs.update navigates the same browser tab",
                    accepted == true && navigated
                        && store.selectedTab?.id == page.id)
                closePopup(enabled.id, in: scope)
                try host.setEnabled(true, id: disabled.id, profile: profile)
                let reenabled = await IntegrationRunner.waitFor { scope.contexts[disabled.id] != nil }
                try check("Re-enabling the imported Chrome CRX loads its runtime", reenabled)
                try host.remove(disabled, profile: profile)
                try check(
                    "Removal unloads the context and removes the local catalog entry",
                    scope.contexts[disabled.id] == nil
                        && !host.items(in: profile).contains { $0.id == disabled.id })
                for shouldEnable in [false, true] {
                    let action = shouldEnable ? "启用" : "停用"
                    let sheet = try await openManagement(in: window, button: action)
                    let done = RuntimeUIRunner.control("完成", role: .button, in: sheet)
                    defer {
                        if window.attachedSheet === sheet { _ = done?.accessibilityPerformPress?() }
                    }
                    func refreshHintVisible() -> Bool {
                        RuntimeUIRunner.control("需要刷新页面才能生效。", role: .staticText, in: sheet) != nil
                    }
                    try check(
                        "A fresh management sheet has no refresh hint before \(action)", !refreshHintVisible()
                    )
                    let toggle = RuntimeUIRunner.control(action, role: .button, in: sheet)
                    let pressed = toggle?.accessibilityPerformPress?() == true
                    let changed = await IntegrationRunner.waitFor {
                        host.items(in: profile).first { $0.id == enabled.id }?.enabled == shouldEnable
                            && (scope.contexts[enabled.id] != nil) == shouldEnable
                    }
                    try check("The management sheet applies \(action)", pressed && changed)
                    let hintAppeared = await IntegrationRunner.waitFor { refreshHintVisible() }
                    try check("The management sheet shows a page refresh hint after \(action)", hintAppeared)
                    _ = done?.accessibilityPerformPress?()
                    let closed = await IntegrationRunner.waitFor { window.attachedSheet == nil }
                    try check("The management sheet closes after \(action)", closed)
                }
            } else {
                let firstURL = fixture.appendingPathComponent("one")
                let first = try await openPage(firstURL, in: initialSpace, store: store)
                let scope = try require(
                    host.currentScope(in: profile), "First WebExtension scope not available")
                let anchor = await IntegrationRunner.waitFor { popupAnchor(in: window.contentView) != nil }
                try check("AppKit window hosts the browser's extensions toolbar control", anchor)

                let zip = try require(ArcReplicaApplication.argument("--extension-zip"), "Missing ZIP fixture")
                let crx = try require(ArcReplicaApplication.argument("--extension-crx"), "Missing CRX fixture")
                let bad = try require(ArcReplicaApplication.argument("--extension-invalid"), "Missing invalid archive fixture")
                let cancelled = try await host.install(from: URL(fileURLWithPath: zip), profile: profile) {
                    _ in false
                }
                try check(
                    "Cancellation installs nothing and loads no context",
                    cancelled == nil && host.items(in: profile).isEmpty && scope.contexts.isEmpty)
                do {
                    _ = try await host.install(from: URL(fileURLWithPath: bad), profile: profile) { _ in true
                    }
                    try check("Malformed CRX is refused", false)
                } catch is LocalWebExtensionPackage.ImportError {
                    try check(
                        "Malformed CRX is refused", host.items(in: profile).isEmpty && scope.contexts.isEmpty)
                }

                var permissionSummary: WebExtensionHost.PermissionSummary?
                let zipItem = try require(
                    try await host.install(from: URL(fileURLWithPath: zip), profile: profile) {
                        permissionSummary = $0
                        return true
                    }, "ZIP installation returned no item")
                try check(
                    "ZIP manifest requests are shown before activation",
                    permissionSummary?.permissions.contains("cookies") == true
                        && permissionSummary?.hosts.contains("http://127.0.0.1/*") == true)
                let menuIcon = await toolbarMenuIcon(for: zipItem.name, in: window)
                try check(
                    "The real extensions menu shows the packaged action icon in color",
                    isFixtureIcon(menuIcon))
                let firstPopup = try await openPopup(zipItem.id, scope: scope, window: window)
                try check(
                    "Manifest V3 popup runs tabs.query, cookies, scripting.executeScript and storage.local in WebKit",
                    try await result(in: firstPopup) == "A|A|unset|true|verified|unset")
                try check(
                    "Cookie written by the actual extension is sent on the next HTTP request",
                    try await cookieSeen(by: first, at: fixture) == "A")
                closePopup(zipItem.id, in: scope)

                let otherSpace = Space(
                    profileID: profile, title: "Extension isolation", icon: "square", color: "#b0a1e5")
                _ = store.change { $0.spaces.append(otherSpace) }
                let second = try await openPage(
                    fixture.appendingPathComponent("two"), in: otherSpace.id, store: store)
                let secondScope = try require(
                    host.currentScope(in: profile), "Second WebExtension scope not available")
                let secondLoaded = await IntegrationRunner.waitFor { secondScope.contexts[zipItem.id] != nil }
                try check(
                    "The isolated Space has a separate controller and Cookie store",
                    secondLoaded && secondScope !== scope
                        && first.web.configuration.websiteDataStore.identifier
                            != second.web.configuration.websiteDataStore.identifier
                )
                let secondPopup = try await openPopup(zipItem.id, scope: secondScope, window: window)
                try check(
                    "Extension queries can see only the current isolated Space and its own Cookie/storage",
                    try await result(in: secondPopup) == "B|B|unset|true|verified|unset")
                closePopup(zipItem.id, in: secondScope)

                let newProfile = BrowserProfile(name: "Extension isolation Profile")
                let profileSpace = Space(
                    profileID: newProfile.id, title: "Extension-free Profile", icon: "square",
                    color: "#b0a1e5")
                _ = store.change {
                    $0.profiles.append(newProfile)
                    $0.spaces.append(profileSpace)
                }
                _ = try await openPage(
                    fixture.appendingPathComponent("three"), in: profileSpace.id, store: store)
                try check(
                    "Another Profile neither lists nor runs the installed extension",
                    host.items(in: newProfile.id).isEmpty
                        && host.currentScope(in: newProfile.id)?.contexts.isEmpty == true)

                store.select(first.id)
                let selected = await IntegrationRunner.waitFor { store.selectedTab?.id == first.id }
                try check("Returns to the original tab without crossing isolation", selected)
                let confirmed = try require(
                    try await host.install(from: URL(fileURLWithPath: crx), profile: profile) { _ in true },
                    "CRX installation returned no item")
                try check(
                    "A Chrome-packed CRX activates in the original Profile",
                    confirmed.name == "WebExtension CRX fixture"
                        && scope.contexts[confirmed.id]?.webExtension.manifestVersion == 3)
                let fallbackIcon = await toolbarMenuIcon(for: confirmed.name, in: window)
                try check(
                    "The real extensions menu shows a non-template fallback for a package without an icon",
                    fallbackIcon?.isTemplate == false && fallbackIcon?.size == menuIcon?.size)
                try host.setEnabled(false, id: confirmed.id, profile: profile)
                try check(
                    "Disabling unloads the CRX from active stores",
                    scope.contexts[confirmed.id] == nil
                        && secondScope.contexts[confirmed.id] == nil)

                if let path = ArcReplicaApplication.argument("--extension-original") {
                    // The original popup initializes storage and queries the active tab. No account button is clicked.
                    let original = URL(fileURLWithPath: path).appendingPathComponent("manifest.json")
                    let installed = try require(
                        try await host.install(from: original, profile: profile) { _ in true },
                        "Original extension was not installed")
                    let popup = try await openPopup(installed.id, scope: scope, window: window)
                    let status = try await result(
                        in: popup,
                        script: """
                            const users = document.querySelectorAll('#user-list li');
                            if (!users.length) return null;
                            return [document.title, document.querySelector('#page-host').textContent,
                                    document.querySelector('#reload-extension').hidden].join('|');
                            """)
                    try check(
                        "Unmodified chrome-switch-user manifest, popup HTML, script, storage, and active tab work",
                        installed.name == "码上制造切换用户" && status.hasPrefix("切换登录用户|")
                            && status.hasSuffix("|true"))
                    closePopup(installed.id, in: scope)
                    try host.remove(installed, profile: profile)
                }
            }
        } catch {
            checks.append(.init(name: "Extension runtime: \(error.localizedDescription)", passed: false))
        }
        try? ArcVerificationReport(checks: checks).write(to: output, formatting: [], options: .atomic)
    }

    private static func toolbarMenuIcon(for name: String, in window: NSWindow) async -> NSImage? {
        guard let anchor = popupAnchor(in: window.contentView) else { return nil }
        let point = anchor.convert(NSPoint(x: anchor.bounds.midX, y: anchor.bounds.midY), to: nil)
        guard let down = IntegrationRunner.mouseEvent(.leftMouseDown, at: point, in: window),
            let up = IntegrationRunner.mouseEvent(.leftMouseUp, at: point, in: window, timestamp: down.timestamp)
        else { return nil }
        var icon: NSImage?
        let observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main
        ) { note in
            guard let menu = note.object as? NSMenu else { return }
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                icon = menu.item(withTitle: name)?.image
                menu.cancelTrackingWithoutAnimation()
            }
        }
        defer {
            NotificationCenter.default.removeObserver(observer)
            dismissExtensionPanel()
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.postEvent(up, atStart: true)
        window.sendEvent(down)
        _ = await IntegrationRunner.waitFor {
            if icon == nil { icon = displayedExtensionIcon(named: name) }
            return icon != nil
        }
        return icon
    }

    /// The extensions panel draws the same colored action icon the old menu item carried.
    private static func displayedExtensionIcon(named name: String) -> NSImage? {
        let identifier = "ArcReplica.Extensions.MenuIcon.\(name)"
        for window in NSApp.windows {
            guard let imageView = findIdentifier(identifier, in: window.contentView) as? NSImageView,
                let image = imageView.image, !image.isTemplate
            else { continue }
            return image
        }
        return nil
    }

    private static func dismissExtensionPanel() {
        for window in NSApp.windows
        where findIdentifier("ArcReplica.Extensions.Panel", in: window.contentView) != nil {
            window.close()
        }
    }

    private static func openManagement(in window: NSWindow, button: String) async throws -> NSWindow {
        let anchor = try require(popupAnchor(in: window.contentView), "Extensions toolbar anchor not found")
        _ = anchor.accessibilityPerformPress()
        let panel = NSApp.windows.lazy.filter(\.isVisible).compactMap {
            findIdentifier("ArcReplica.Extensions.Panel", in: $0.contentView)
        }.first
        let label = RuntimeUIRunner.firstMatch(in: panel) { view in
            (view as? NSTextField)?.stringValue == "管理扩展…" ? view : nil
        }
        let row = try require(label?.superview, "Manage extensions menu row not found")
        let point = row.convert(NSPoint(x: row.bounds.midX, y: row.bounds.midY), to: nil)
        let click = IntegrationRunner.mouseEvent(.leftMouseUp, at: point, in: row.window)
        row.mouseUp(with: try require(click, "Could not click Manage extensions"))
        guard
            await IntegrationRunner.waitFor({
                window.attachedSheet.flatMap { RuntimeUIRunner.control(button, role: .button, in: $0) } != nil
            })
        else { throw StateError.invalid("Manage extensions sheet did not show \(button)") }
        return try require(window.attachedSheet, "Manage extensions sheet was dismissed")
    }

    private static func findIdentifier(_ identifier: String, in view: NSView?) -> NSView? {
        RuntimeUIRunner.firstMatch(in: view) { $0.identifier?.rawValue == identifier ? $0 : nil }
    }

    private static func isFixtureIcon(_ image: NSImage?) -> Bool {
        guard let image, !image.isTemplate, let data = image.tiffRepresentation,
            let pixels = NSBitmapImageRep(data: data),
            let left = pixels.colorAt(x: pixels.pixelsWide / 4, y: pixels.pixelsHigh / 2)?.usingColorSpace(
                .sRGB),
            let right = pixels.colorAt(x: pixels.pixelsWide * 3 / 4, y: pixels.pixelsHigh / 2)?
                .usingColorSpace(.sRGB)
        else { return false }
        return left.redComponent > 0.7 && left.blueComponent < 0.4
            && right.blueComponent > 0.7 && right.redComponent < 0.4
    }

    private static func require<T>(_ value: T?, _ error: String) throws -> T {
        guard let value else { throw StateError.invalid(error) }
        return value
    }

    private static func openPage(_ url: URL, in space: UUID, store: BrowserStore) async throws
        -> WebController
    {
        _ = store.change { $0.currentSpaceID = space }
        let id = try require(
            store.open(url.absoluteString, route: false, websiteSpace: space), "Could not open fixture URL")
        let page = try require(store.activeController as? WebController, "WebKit fixture page missing")
        let ready = await IntegrationRunner.waitFor {
            page.url == url && !page.web.isLoading && page.title != nil
        }
        guard page.id == id, ready else {
            throw StateError.invalid("Fixture did not load in the selected tab")
        }
        return page
    }

    @available(macOS 15.4, *)
    private static func openPopup(_ id: UUID, scope: WebExtensionScope, window: NSWindow) async throws
        -> WKWebView
    {
        let anchor = try require(popupAnchor(in: window.contentView), "Extensions toolbar anchor not found")
        let context = try require(scope.contexts[id], "Extension context is not loaded")
        scope.performAction(id, anchoredTo: anchor)
        let action = try require(
            context.action(for: scope.activeTab(for: context)), "Extension action not found")
        guard await IntegrationRunner.waitFor({ action.popupPopover?.isShown == true }) else {
            throw StateError.invalid("Extension popover was not presented")
        }
        return try require(action.popupWebView, "WebKit popup view missing")
    }

    @available(macOS 15.4, *)
    private static func closePopup(_ id: UUID, in scope: WebExtensionScope) {
        guard let context = scope.contexts[id] else { return }
        context.action(for: scope.activeTab(for: context))?.closePopup()
    }

    private static func popupAnchor(in view: NSView?) -> NSView? {
        findIdentifier("ArcReplica.Extensions.PopupAnchor", in: view)
    }

    private static func result(
        in popup: WKWebView, script: String = "return document.body?.dataset.result ?? null;"
    ) async throws -> String {
        for _ in 0..<80 {
            if let value = try? await popup.callAsyncJavaScript(
                script, arguments: [:], in: nil, contentWorld: .page),
                let text = value as? String
            {
                return text
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        throw StateError.invalid("Extension popup did not publish its runtime result")
    }

    private static func cookieSeen(by page: WebController, at fixture: URL) async throws -> String? {
        try await page.web.callAsyncJavaScript(
            "return (await fetch(path)).text();",
            arguments: ["path": fixture.appendingPathComponent("cookie").absoluteString], in: nil,
            contentWorld: .page) as? String
    }
}

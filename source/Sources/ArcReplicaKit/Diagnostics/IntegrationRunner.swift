import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import Security
import WebKit

struct RecordedCheckFailure: Error {
    var name: String
    var expected: String?
    var observed: String?
    var error: String?
}

@MainActor enum IntegrationRunner {
    final class Gate {
        var continuation: CheckedContinuation<Void, Error>?
        init(_ continuation: CheckedContinuation<Void, Error>) { self.continuation = continuation }
        func finish(_ result: Result<Void, Error>) {
            continuation?.resume(with: result)
            continuation = nil
        }
    }
    static func clickElement(_ id: String, in page: WebController, modifiers: NSEvent.ModifierFlags = [])
        async throws
    {
        let web = page.web
        guard await IntegrationRunner.waitFor({ web.window != nil && web.bounds.width > 0 }),
            let window = web.window,
            let center = try await web.callAsyncJavaScript(
                """
                const link = document.getElementById(id);
                link.scrollIntoView({block: 'center'});
                const rect = link.getBoundingClientRect();
                return [rect.x + rect.width / 2, rect.y + rect.height / 2];
                """, arguments: ["id": id], in: nil, contentWorld: .page) as? [Double],
            center.count == 2
        else { throw StateError.invalid("Missing visible element: \(id)") }
        let point = NSPoint(x: center[0], y: web.isFlipped ? center[1] : web.bounds.height - center[1])
        let location = web.convert(point, to: nil)
        if ArcReplicaApplication.checkingHeadlessRuntime {
            // Hidden windows cannot receive AppKit's posted clicks. Deliver to this test view only.
            guard !window.isVisible,
                let down = mouseEvent(.leftMouseDown, at: location, in: window, modifiers: modifiers),
                let up = mouseEvent(.leftMouseUp, at: location, in: window, modifiers: modifiers)
            else { throw StateError.invalid("Missing hidden WebKit link target") }
            web.mouseDown(with: down)
            web.mouseUp(with: up)
        } else {
            try postClick(at: location, in: window, modifiers: modifiers)
        }
    }

    static func mouseEvent(
        _ type: NSEvent.EventType, at point: NSPoint, in window: NSWindow?,
        modifiers: NSEvent.ModifierFlags = [], timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime,
        clickCount: Int = 1
    ) -> NSEvent? {
        NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: modifiers, timestamp: timestamp,
            windowNumber: window?.windowNumber ?? 0, context: nil, eventNumber: 0, clickCount: clickCount,
            pressure: [.leftMouseUp, .rightMouseUp, .otherMouseUp].contains(type) ? 0 : 1)
    }

    static func postClick(at point: NSPoint, in window: NSWindow, modifiers: NSEvent.ModifierFlags = [])
        throws
    {
        for type: NSEvent.EventType in [.leftMouseDown, .leftMouseUp] {
            guard let event = mouseEvent(type, at: point, in: window, modifiers: modifiers) else {
                throw StateError.invalid("Could not create window mouse event")
            }
            NSApp.postEvent(event, atStart: false)
        }
    }

    static func navigation(_ controller: BrowserSession, action: () -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let gate = Gate(continuation)
            controller.onFinish = { gate.finish(.success(())) }
            controller.onFailure = { gate.finish(.failure($0)) }
            Task {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                gate.finish(.failure(StateError.invalid("Navigation timeout")))
            }
            action()
        }
    }
    private static func submitFixtureLogin(_ page: WebController, username: String) async throws {
        guard await waitFor({ !page.web.isLoading && page.web.title == "Fixture One" })
        else { throw StateError.invalid("Login form did not finish loading before submission") }
        try await navigation(page) {
            page.web.callAsyncJavaScript(
                """
                const form = document.querySelector('#pass').form;
                form.method = 'post'; form.action = '/submitted';
                document.querySelector('#user').value = username;
                document.querySelector('#pass').value = 'fixture-new';
                form.requestSubmit();
                """, arguments: ["username": username], in: nil, in: .page, completionHandler: nil)
        }
        guard
            await waitFor({
                !page.web.isLoading && page.web.url?.path == "/two" && page.web.title == "Fixture Two"
            })
        else { throw StateError.invalid("Login submission did not finish its redirect") }
    }

    private static func checkCredentialEdits(
        _ credentials: CredentialStore, file: URL, service: String, site: CredentialSite, profile: UUID,
        check: (String, Bool) -> Void
    ) throws {
        let uppercase = Credential(
            host: site.host, username: "Admin", password: "uppercase-fixture",
            origin: site.origin, profileID: profile)
        let lowercase = Credential(
            host: site.host, username: "admin", password: "lowercase-fixture",
            origin: site.origin, profileID: profile)
        try credentials.save(uppercase)
        try credentials.save(lowercase)
        defer {
            credentials.delete(uppercase.id)
            credentials.delete(lowercase.id)
        }
        let lowerMatches = credentials.matchingAccounts(
            at: site, profileID: profile, username: lowercase.username)
        let upperMatches = credentials.matchingAccounts(
            at: site, profileID: profile, username: uppercase.username)
        check(
            "Account identity preserves case and separates distinct logins",
            lowerMatches.map(\.id) == [lowercase.id] && upperMatches.map(\.id) == [uppercase.id])
        guard let beforeUse = lowerMatches.first else {
            throw StateError.invalid("Missing credential edit fixture")
        }
        let duplicate = Credential(
            host: site.host, username: lowercase.username, password: "duplicate-fixture",
            origin: site.origin, profileID: profile)
        let duplicateRejected: Bool
        do {
            try credentials.save(duplicate)
            duplicateRejected = false
        } catch CredentialStore.EditError.duplicate { duplicateRejected = true }
        var renamed = beforeUse
        renamed.username = uppercase.username
        let renameRejected: Bool
        do {
            try credentials.save(renamed, replacing: beforeUse)
            renameRejected = false
        } catch CredentialStore.EditError.duplicate { renameRejected = true }
        check(
            "Creating or renaming to the same account never overwrites an existing entry",
            duplicateRejected && renameRejected && credentials.all.count == 2)

        credentials.touch(beforeUse.id)
        var edited = beforeUse
        edited.note = "Fixture note after use"
        try credentials.save(edited, replacing: beforeUse)
        guard let original = credentials.all.first(where: { $0.id == edited.id }) else {
            throw StateError.invalid("Missing edited credential fixture")
        }
        check(
            "Using a saved login lets its open editor save and retains the use timestamp",
            original.note == edited.note && original.lastUsedAt != nil)

        let second = CredentialStore(vault: CredentialVault(file: file, keychainService: service))
        var newer = original
        newer.password = "newer-fixture"
        try second.save(newer, replacing: original)
        var draft = original
        draft.note = "Unsaved fixture draft"
        let staleRejected = (try? credentials.save(draft, replacing: original)) == nil
        credentials.reload()
        let stillRejected: Bool
        do {
            try credentials.save(draft, replacing: original)
            stillRejected = false
        } catch CredentialStore.EditError.changed { stillRejected = true }
        check(
            "Reloading after another writer changes an entry does not let an old draft replace it",
            staleRejected && stillRejected && credentials.error == nil
                && credentials.all.first(where: { $0.id == original.id })?.password == newer.password)
    }

    static func cookies(_ data: WKWebsiteDataStore) async -> [HTTPCookie] {
        await withCheckedContinuation { continuation in
            data.httpCookieStore.getAllCookies { continuation.resume(returning: $0) }
        }
    }

    private static func checkAssetReloads(
        page: WebController, store: BrowserStore, fixture: String, check: (String, Bool) -> Void
    ) async throws {
        let cases = [
            ("page", "Module failed", "Current version"), ("toolbar", "Module failed", "Current version"),
            ("healthy", "Previous version", "Previous version"),
            ("force", "Previous version", "Current version"),
            ("missing", "Module failed", "Module failed"),
            ("chunk", "Module failed", "Current version"),
        ]
        for (action, title, expected) in cases {
            let address = fixture + "/asset-reload/\(action)/index?tenant=fixture#/detail"
            try await navigation(page) { page.load(address) }
            guard await waitFor({ page.web.title == title && !page.web.isLoading }) else {
                throw StateError.invalid("Missing initial module state for \(action) reload")
            }
            _ = try await page.web.evaluateJavaScript(
                """
                document.cookie = 'assetSession=fixture; path=/';
                sessionStorage.setItem('assetRoute', location.hash);
                document.title = 'Reload requested';
                """)
            if action == "page" || action == "chunk" {
                try await clickElement("retry", in: page)
            } else {
                store.perform(action == "force" ? .reloadFromOrigin : .reload)
            }
            let ready = await waitFor { page.web.title == expected && !page.web.isLoading }
            let sessionIntact =
                try await page.web.evaluateJavaScript(
                    """
                    document.cookie.split('; ').includes('assetSession=fixture') &&
                    sessionStorage.getItem('assetRoute') === location.hash &&
                    sessionStorage.getItem(location.pathname) === '2'
                    """) as? Bool
            check(
                "Cache policy for \(action) reload renders \(expected) with the original URL and session",
                ready && page.web.url?.absoluteString == address && sessionIntact == true)
        }
    }

    private static func checkRuleNavigation(in directory: URL, check: (String, Bool) -> Void) async throws {
        let store = BrowserStore(
            file: directory.appendingPathComponent("rules/session.json"),
            primaryDataStore: { _ in .nonPersistent() })
        let server = GapProbeServer()
        defer {
            store.dispose()
            server.stop()
        }
        let origin = "http://127.0.0.1:\(try server.start())"
        let profile = store.state.currentSpace.profileID
        let earlierPage = store.makeTransientController(profileID: profile)
        defer { earlierPage.dispose() }
        store.change { $0.profiles[0].blocksAdsAndTrackers = true }
        guard let id = store.open(origin + "/cold", route: false), let tab = store.tab(id),
            let page = store.controller(tab) as? WebController
        else { throw StateError.invalid("Missing cold-start tab") }
        let loaded = await waitFor { page.web.title == "gap-probe" && !page.web.isLoading }
        let images =
            try await page.web.evaluateJavaScript("Array.from(document.images, img => img.naturalWidth)")
            as? [Int]
        check(
            "A normal tab created during compilation blocks its first matching image and loads the control",
            loaded && images == [1, 0] && server.seen("/pixel.gif") && !server.seen("/tracker.gif"))

        var other = UUID()
        store.change { other = $0.addProfile(name: "Switch during compile") }
        guard let race = store.makeTransientController(profileID: other) as? WebController else {
            throw StateError.invalid("Missing toggle fixture")
        }
        defer { race.dispose() }
        try await navigation(race) {
            store.change { $0.profiles[1].blocksAdsAndTrackers = true }
            race.load(origin + "/disabled")
            store.change { $0.profiles[1].blocksAdsAndTrackers = false }
        }
        let allowed =
            try await race.web.evaluateJavaScript("Array.from(document.images, img => img.naturalWidth)")
            as? [Int]
        check(
            "Disabling during compilation leaves the pending navigation unfiltered",
            allowed == [1, 1] && server.seen("/tracker.gif"))
    }

    static func waitFor(
        poll interval: Duration = .milliseconds(20), timeout: Duration = .seconds(3),
        _ condition: () -> Bool
    ) async -> Bool {
        let deadline = ContinuousClock.now + timeout
        repeat {
            if condition() { return true }
            try? await Task.sleep(for: interval)
        } while ContinuousClock.now < deadline
        return condition()
    }

    private static func sidebarIcon(_ title: String, in window: NSWindow, matches hex: String) async -> Bool {
        await waitFor {
            guard let row = RuntimeUIRunner.control(title, role: .button, in: window),
                let frame = row.accessibilityFrame?()
            else { return false }
            return RuntimeUIRunner.windowColor(
                inStripOfRow: frame, from: frame.minX, width: 64, in: window, matches: hex)
        }
    }
    static func waitForDocument(_ expression: String, in web: WKWebView, timeout: Duration = .seconds(3))
        async -> Bool
    {
        let until = ContinuousClock.now + timeout
        repeat {
            let value = await invokeWebScript(
                on: web, "return (\(expression))", contentWorld: .page)
            if value as? Bool == true { return true }
            if ContinuousClock.now >= until { break }
            try? await Task.sleep(for: .milliseconds(10))
        } while ContinuousClock.now < until
        return false
    }

    private static func checkLateSplitFocus(
        left: WebController, right: WebController, fixture: String, window: NSWindow, store: BrowserStore
    ) async throws {
        func signal(_ action: String) async throws {
            guard let url = URL(string: fixture + "/__focus/" + action),
                let response = try await URLSession.shared.data(from: url).1 as? HTTPURLResponse,
                response.statusCode == 204
            else { throw StateError.invalid("Fixture did not acknowledge " + action) }
        }
        let address = fixture + "/one?focus=held"
        left.load(address)
        try await signal("pending")
        do {
            try await clickElement("note", in: right)
            guard
                await waitForDocument(
                    "document.activeElement.id === 'note' && document.hasFocus()", in: right.web)
            else { throw StateError.invalid("The clicked field did not acquire focus in the right pane") }
            RuntimeUIRunner.sendKey("a", code: 0, to: window)
            guard await waitForDocument("document.getElementById('note').value === 'a'", in: right.web),
                store.typeTravelQuery.isEmpty
            else { throw StateError.invalid("First keystroke missed the right pane during navigation") }
        } catch {
            try? await signal("release")
            throw error
        }
        try await signal("release")
        guard await waitFor({ left.web.url?.absoluteString == address && !left.web.isLoading }) else {
            throw StateError.invalid("The held left page never finished navigation")
        }
        RuntimeUIRunner.sendKey("b", code: 11, to: window)
        guard
            await waitForDocument(
                "document.hasFocus() && document.activeElement.id === 'note' && document.activeElement.value === 'ab'",
                in: right.web),
            try await left.web.evaluateJavaScript("document.getElementById('note').value") as? String == "",
            WebController.focused(in: window) === right, store.typeTravelQuery.isEmpty
        else { throw StateError.invalid("Late navigation diverted input away from the right pane") }
    }

    private static func passwordMenuEnabled(for field: String, in web: WKWebView) async throws -> Bool {
        guard let window = web.window, let item = WebController.systemPasswordsItem, let menu = item.menu
        else { return false }
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(web)
        menu.supermenu?.update()
        menu.update()
        let focused =
            try await web.callAsyncJavaScript(
                """
                const input = document.querySelector('input[autocomplete="' + field + '"]');
                input.focus();
                await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
                return document.hasFocus() && document.activeElement === input;
                """, arguments: ["field": field], in: nil, contentWorld: .defaultClient) as? Bool
        guard focused == true else { return false }
        // WebKit validates editing commands asynchronously while AppKit tracks the menu.
        // Inspect the menu without invoking the picker or accessing a credential.
        var enabled = false
        let deadline = Date().addingTimeInterval(2)
        let validate: @MainActor @Sendable () -> Void = {
            menu.update()
            enabled = item.isEnabled
            if enabled || Date() >= deadline { menu.cancelTracking() }
        }
        let timer = Timer(timeInterval: 0.1, repeats: true) { _ in
            MainActor.assumeIsolated { validate() }
        }
        RunLoop.main.add(timer, forMode: .eventTracking)
        defer { timer.invalidate() }
        menu.popUp(positioning: item, at: .zero, in: web)
        return enabled
    }
    private static func passwordPanelVisible() -> Bool {
        let services = NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.apple.AutoFillPanelService")
        guard !services.isEmpty,
            let windows = CGWindowListCopyWindowInfo(
                [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return false }
        let pids = Set(services.map(\.processIdentifier))
        return windows.contains { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, pids.contains(pid),
                let bounds = window[kCGWindowBounds as String] as? [String: CGFloat]
            else { return false }
            // The service can keep a small caret window after its chooser closes.
            return min(bounds["Width"] ?? 0, bounds["Height"] ?? 0) > 32
        }
    }
    private static func openPasswordPanel(usingShortcut: Bool, store: BrowserStore) async -> Bool {
        guard !passwordPanelVisible(), let menu = WebController.systemPasswordsItem?.menu,
            let bar = NSApp.mainMenu
        else { return false }
        // Bound a failed menu activation so that this opt-in UI check can finish.
        let cancel: @MainActor @Sendable () -> Void = { menu.cancelTracking() }
        let timeout = Timer(timeInterval: 3, repeats: false) { _ in MainActor.assumeIsolated { cancel() } }
        RunLoop.main.add(timeout, forMode: .eventTracking)
        defer { timeout.invalidate() }
        if usingShortcut {
            let shortcut = BrowserCommands.definition(.systemFillPassword).effectiveShortcut(in: store.state)
            guard RuntimeUIRunner.performCommandKey(shortcut.key, modifiers: shortcut.modifiers)
            else { return false }
        } else {
            guard
                let menu = bar.items.compactMap(\.submenu).first(where: {
                    $0.title == BrowserCommands.passwordMenuTitle
                })
            else { return false }
            menu.update()
            let index = menu.indexOfItem(withRepresentedObject: BrowserCommandID.systemFillPassword.rawValue)
            guard index >= 0, menu.item(at: index)?.isEnabled == true else { return false }
            menu.performActionForItem(at: index)
        }
        return await waitFor {
            NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.AutoFillPanelService"
                && passwordPanelVisible()
        }
    }
    static func run(store: BrowserStore, window: NSWindow, output: URL) async {
        var checks: [[String: Any]] = []
        func check(
            _ name: String, _ pass: Bool, expected: String? = nil, observed: String? = nil,
            error: String? = nil
        ) {
            var item: [String: Any] = ["name": name, "passed": pass]
            if let expected { item["expected"] = expected }
            if let observed { item["observed"] = observed }
            if let error { item["error"] = error }
            checks.append(item)
        }
        func passed(_ name: String, _ pass: Bool) { check(name, pass) }
        let resources = Bundle.main.resourceURL?.standardizedFileURL.path ?? ""
        check(
            "Design resources load from the packaged application",
            !resources.isEmpty
                && DesignResources.bundleURL.standardizedFileURL.path.hasPrefix(resources + "/"))
        check(
            "Application identity matches bundled Info.plist",
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                == AppIdentity.current.version)
        let args = CommandLine.arguments
        let fixture =
            args.firstIndex(of: "--fixture").flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
            ?? "http://127.0.0.1:8766"
        let workspaceStage = args.firstIndex(of: "--workspace-stage").flatMap {
            args.indices.contains($0 + 1) ? args[$0 + 1] : nil
        }
        var latencySamples: [[String: Any]]?
        var probe: [String: Any]?
        defer {
            let failed = checks.filter { !($0["passed"] as? Bool ?? false) }.count
            var report: [String: Any] = [
                "checks": checks, "passed": checks.count - failed, "failed": failed, "fixture": fixture,
                "executable_path": Bundle.main.executableURL?.path ?? "",
                "os": ProcessInfo.processInfo.operatingSystemVersionString, "engine": "WKWebView",
                "timestamp": ISO8601DateFormatter().string(from: Date()),
            ]
            report["workspace_stage"] = workspaceStage
            report["latency_samples"] = latencySamples
            if let probe { report["probe"] = probe }
            if let data = try? JSONSerialization.data(
                withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
            {
                try? data.write(to: output)
            }
            if failed > 0 { fputs("Integration failures: \(failed)\n", stderr) }
        }
        do {
            if workspaceStage == "latency-seed" || workspaceStage == "latency" {
                guard store.integrationVaultService != nil, let url = URL(string: fixture),
                    url.host == "127.0.0.1"
                else { throw StateError.invalid("UI latency requires an isolated loopback session") }
                let pageInput = args.contains("--page-input")
                if workspaceStage == "latency-seed" {
                    try await seedLatencySession(store: store, fixture: fixture, pageInput: pageInput)
                } else {
                    latencySamples = try await measureWorkspaceLatency(
                        store: store, window: window, fixture: fixture, pageInput: pageInput)
                }
                check("Workspace latency stage completed", true)
                return
            }
            if let workspaceStage {
                try await checkWorkspace(
                    stage: workspaceStage, fixture: fixture, store: store,
                    window: window, check: passed)
                return
            }
            let profileA = store.state.currentSpace.profileID
            store.open(fixture + "/one")
            let first = store.state.selectedTab!
            let controller = (store.controller(first) as! WebController)
            try await navigation(controller) { controller.load(fixture + "/one") }
            let firstReady = await waitFor {
                !controller.web.isLoading && controller.web.title == "Fixture One"
            }
            check("Real HTTP navigation and document title", firstReady)
            check(
                "Sidebar renders the declared cross-origin SVG after an invalid favicon candidate",
                await sidebarIcon("Fixture One", in: window, matches: "E31B70"))
            let web = controller.web
            let httpUserAgent =
                try await web.evaluateJavaScript("document.querySelector('main').dataset.userAgent")
                as? String
            let pageUserAgent = try await web.evaluateJavaScript("navigator.userAgent") as? String
            check(
                "HTTP requests and page scripts see the same Safari-compatible WebKit user agent",
                httpUserAgent == pageUserAgent && pageUserAgent?.contains("AppleWebKit/") == true
                    && pageUserAgent?.contains(" Version/") == true
                    && pageUserAgent?.contains(" Safari/") == true)
            // Real audio: the fixture page starts a looping WAV on demand, so the private
            // `_isPlayingAudio` KVO path and the DOM mirror both see a real media element.
            try await controller.web.evaluateJavaScript(
                "(function(){ document.getElementById('tone').play().catch(() => {}); return 'requested'; })()"
            )
            var playing = false
            for _ in 0..<75 {
                playing =
                    store.playingTabIDs.contains(first.id)
                    || (controller.web.value(forKey: "_isPlayingAudio") as? Bool) == true
                if playing { break }
                try await Task.sleep(nanoseconds: 20_000_000)
            }
            check("A page that starts audio marks its tab as playing", playing)
            let siteDefault =
                try await controller.web.evaluateJavaScript("siteMedia.muted && siteMedia.volume === 0.25")
                as? Bool
            check("Default tab playback preserves a website's own mute and volume", siteDefault == true)
            store.setMuted(true, for: first.id)
            var domMuted = false
            for _ in 0..<75 {
                let value = try? await controller.web.evaluateJavaScript(
                    "document.getElementById('tone').muted")
                if (value as? Bool) == true {
                    domMuted = true
                    break
                }
                try await Task.sleep(nanoseconds: 20_000_000)
            }
            check("Muting a tab mirrors onto the page's media elements", domMuted)
            check("Mute is stored on the tab", store.tab(first.id)?.isMuted == true)
            store.setVolume(0.4, for: first.id)
            _ = try await controller.web.evaluateJavaScript(
                """
                const group = document.createElement('div');
                const late = group.appendChild(document.createElement('video'));
                late.id = 'lateMedia'; late.volume = 0.75; document.body.appendChild(group); true
                """)
            let dynamic =
                try await controller.web.evaluateJavaScript(
                    "lateMedia.muted && Math.abs(lateMedia.volume - 0.4) < 0.001 && Math.abs(siteMedia.volume - 0.4) < 0.001"
                ) as? Bool
            check("New media inside an inserted subtree inherits both tab overrides", dynamic == true)
            store.setMuted(false, for: first.id)
            store.setVolume(1, for: first.id)
            var domUnmuted = false
            for _ in 0..<75 {
                let value = try? await controller.web.evaluateJavaScript(
                    "document.getElementById('tone').muted")
                if (value as? Bool) == false {
                    domUnmuted = true
                    break
                }
                try await Task.sleep(nanoseconds: 20_000_000)
            }
            check("Unmuting clears the media element flag", domUnmuted)
            let restoredMedia =
                try await controller.web.evaluateJavaScript(
                    "siteMedia.muted && siteMedia.volume === 0.25 && !lateMedia.muted && lateMedia.volume === 0.75"
                ) as? Bool
            check(
                "Removing tab overrides restores each element's original mute and volume",
                restoredMedia == true)
            _ = try? await controller.web.evaluateJavaScript(
                "(function(){ document.getElementById('tone').pause(); return 'paused'; })()")
            try await RuntimeUIRunner.checkFailedReload(store: store, window: window, check: passed)
            try await checkRuleNavigation(
                in: store.repository.file.deletingLastPathComponent(), check: passed)
            _ = try await web.evaluateJavaScript("window.reuseMarker = 'still here'")
            let distinct = store.open(fixture + "/one?variant=2")
            let countBeforeReuse = store.state.tabs.count
            let reopened = store.open(fixture + "/one")
            let marker = try await web.evaluateJavaScript("window.reuseMarker") as? String
            check(
                "Opening an existing URL focuses its live tab without adding a duplicate",
                distinct != nil && distinct != first.id && reopened == first.id
                    && store.state.selectedTab?.id == first.id && store.state.tabs.count == countBeforeReuse
                    && store.activeController === controller && marker == "still here")
            if let distinct, distinct != first.id { store.close(distinct) }
            let home = store.state.currentSpaceID
            let countBeforeSpaceSwitch = store.state.tabs.count
            store.change { _ = $0.addSpace(title: "Command Bar Check", profileID: profileA) }
            window.makeKeyAndOrderFront(nil)
            store.palette = .newTab
            let editing = await RuntimeUIRunner.submitPalette(fixture + "/one", expecting: "", in: window)
            let backInOriginalSpace = await waitFor {
                store.palette == nil && store.state.currentSpaceID == home
                    && store.state.selectedTab?.id == first.id
                    && web.window === window
            }
            let savedMarker = try await web.evaluateJavaScript("window.reuseMarker") as? String
            check(
                "Command bar Return reuses a live tab across spaces in its profile",
                editing && backInOriginalSpace && store.state.tabs.count == countBeforeSpaceSwitch
                    && store.activeController === controller && savedMarker == "still here")
            window.makeFirstResponder(web)
            _ = try await web.evaluateJavaScript("document.querySelector('#pass').focus()")
            let readyForPassword = await controller.focusLoginField()
            web.insertText("fixture-only")
            let passwordOnly =
                try await web.evaluateJavaScript(
                    "document.activeElement.id === 'pass' && document.querySelector('#pass').value === 'fixture-only' && document.querySelector('#user').value === ''"
                ) as? Bool
            check(
                "Focused password receives native input without changing username",
                readyForPassword && passwordOnly == true)
            _ = try await web.evaluateJavaScript("document.querySelector('#new').focus()")
            let acceptsNew = await controller.focusLoginField()
            let stayedOnNew = try await web.evaluateJavaScript("document.activeElement.id === 'new'") as? Bool
            check(
                "New-password field keeps focus and declines existing login",
                !acceptsNew && stayedOnNew == true)
            if #available(macOS 15.0, *),
                NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Passwords") != nil
            {
                for field in ["username", "current-password"] {
                    let enabled = try await passwordMenuEnabled(for: field, in: controller.web)
                    check("System Edit menu enables Passwords for the focused \(field) field", enabled)
                }
            }
            controller.updatePageInfo()  // Settle title KVO that may arrive after didFinish.
            let beforeDuplicateInfo = store.state
            controller.updatePageInfo()
            check(
                "Duplicate page metadata does not republish the full session",
                store.state == beforeDuplicateInfo)
            let fixtureMark =
                try await controller.web.evaluateJavaScript("document.querySelector('main').dataset.fixture")
                as? String
            let body = try await controller.web.evaluateJavaScript("document.body.textContent") as? String
            check(
                "Real page DOM",
                fixtureMark == "one" && body?.contains("Arc integration fixture") == true)
            let findResult = await withCheckedContinuation { continuation in
                controller.web.find("integration fixture", configuration: WKFindConfiguration()) { result in
                    continuation.resume(returning: result.matchFound)
                }
            }
            check("Native in-page find", findResult)
            check(
                "Command-T menu dispatch",
                RuntimeUIRunner.performCommandKey("t") && store.palette == .newTab)
            store.palette = nil
            try await navigation(controller) {
                controller.web.evaluateJavaScript("document.getElementById('next').click()")
            }
            check("Link navigation", controller.web.url?.path == "/two")
            check(
                "The same sidebar row updates to the origin favicon.ico on a page with no icon link",
                await sidebarIcon("Fixture Two", in: window, matches: "12804C"))
            let passwordStep = await controller.focusLoginField()
            let focusedPassword =
                try await web.evaluateJavaScript("document.activeElement.id === 'pass'") as? Bool
            check("Password-only step focuses the current password", passwordStep && focusedPassword == true)
            let history = controller.pageHistory()
            check(
                "Current page history lists the document just left",
                history.contains {
                    $0.place == .back && $0.steps == 1 && $0.url.path == "/one" && $0.title == "Fixture One"
                }
                    && history.contains { $0.place == .current && $0.url.path == "/two" && $0.title == "Fixture Two" }
                    && !history.contains { $0.place == .forward },
                expected: "back 1 Fixture One /one; current Fixture Two /two; no forward",
                observed: history.map { "\($0.place.rawValue):\($0.steps):\($0.title):\($0.url.path)" }
                    .joined(separator: " | "))
            let backMenu = RuntimeUIRunner.openNavigationHoldMenu(InterfaceID.command(.back), in: window)
            let reloadMenu = RuntimeUIRunner.openNavigationHoldMenu(InterfaceID.command(.reload), in: window)
            check(
                "Holding back shows this page's history with the current document marked",
                backMenu?.items.contains {
                    ($0.accessibilityIdentifier() == InterfaceID.pageHistory(place: "back", steps: 1)
                        || $0.identifier?.rawValue == InterfaceID.pageHistory(place: "back", steps: 1))
                        && $0.title == "Fixture One" && $0.isEnabled
                } == true
                    && backMenu?.items.contains {
                        ($0.accessibilityIdentifier() == InterfaceID.pageHistory(place: "current", steps: 0)
                            || $0.identifier?.rawValue == InterfaceID.pageHistory(place: "current", steps: 0))
                            && $0.state == .on && $0.isEnabled == false
                    } == true,
                expected: "enabled Fixture One back row and a checked current row",
                observed: backMenu?.items.map {
                    "\($0.identifier?.rawValue ?? ""):\($0.title):\($0.state == .on ? "on" : "off"):\($0.isEnabled)"
                }.joined(separator: " | ") ?? "menu did not open")
            check(
                "Holding reload offers a reload from the origin",
                reloadMenu?.items.contains { $0.browserCommand == .reload && $0.isEnabled } == true
                    && reloadMenu?.items.contains { $0.browserCommand == .reloadFromOrigin && $0.isEnabled } == true,
                expected: "reload and reload from origin",
                observed: reloadMenu?.items.map { "\($0.title):\($0.isEnabled)" }.joined(separator: " | ")
                    ?? "menu did not open")
            try await navigation(controller) {
                _ = RuntimeUIRunner.performNavigationHoldItem(
                    InterfaceID.pageHistory(place: "back", steps: 1), in: backMenu)
            }
            check(
                "Native back-forward list", controller.web.url?.path == "/one" && controller.web.canGoForward)
            let forwardHistory = controller.pageHistory()
            let forwardMenu = RuntimeUIRunner.openNavigationHoldMenu(InterfaceID.command(.forward), in: window)
            check(
                "Holding forward shows the same page history",
                forwardHistory.contains {
                    $0.place == .forward && $0.steps == 1 && $0.url.path == "/two" && $0.title == "Fixture Two"
                }
                    && forwardMenu?.items.contains {
                        ($0.accessibilityIdentifier() == InterfaceID.pageHistory(place: "forward", steps: 1)
                            || $0.identifier?.rawValue == InterfaceID.pageHistory(place: "forward", steps: 1))
                            && $0.title == "Fixture Two" && $0.isEnabled
                    } == true,
                expected: "forward 1 Fixture Two /two",
                observed: (forwardMenu?.items.map {
                    "\($0.identifier?.rawValue ?? ""):\($0.title):\($0.isEnabled)"
                }.joined(separator: " | ") ?? "menu did not open"))
            try await navigation(controller) {
                _ = RuntimeUIRunner.performNavigationHoldItem(
                    InterfaceID.pageHistory(place: "forward", steps: 1), in: forwardMenu)
            }
            check("Choosing a forward entry returns to that document", controller.web.url?.path == "/two")
            let returnMenu = RuntimeUIRunner.openNavigationHoldMenu(InterfaceID.command(.back), in: window)
            try await navigation(controller) {
                _ = RuntimeUIRunner.performNavigationHoldItem(
                    InterfaceID.pageHistory(place: "back", steps: 1), in: returnMenu)
            }
            check(
                "Choosing the previous entry restores the login document",
                controller.web.url?.path == "/one" && controller.web.canGoForward)
            // Back on the two-field login page, exercise the vault end to end.
            let vaultHost = controller.web.url?.host ?? ""
            check(
                "Vault entry matches its own page host and rejects an unrelated one",
                Credential(host: vaultHost, username: "fixture", password: "x").matches(pageHost: vaultHost)
                    && !Credential(host: "unrelated.invalid", username: "fixture", password: "x")
                        .matches(pageHost: vaultHost)
            )
            // Document identity comes back from WebKit asynchronously after a history traversal.
            _ = await waitFor { controller.credentialTarget() != nil }
            guard let service = store.integrationVaultService, let pageURL = web.url,
                let target = controller.credentialTarget()
            else {
                throw StateError.invalid(
                    "Missing isolated integration vault or visible fixture (vault: \(store.integrationVaultService != nil), key: \(window.isKeyWindow), mounted: \(controller.web.window === window), document: \(controller.credentialDocument != nil), palette: \(store.palette != nil))"
                )
            }
            let site = target.site
            let origin = site.origin
            defer {
                let key: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                ]
                _ = SecItemDelete(key as CFDictionary)
            }
            let testCredentials = store.credentials
            let vaultFile = store.repository.file.deletingLastPathComponent().appendingPathComponent(
                "vault.arcvault")
            testCredentials.autofill = false
            let editorOrigin = "http://192.0.2.42:82"
            let editorSaved = await RuntimeUIRunner.addPassword(
                for: editorOrigin + "/login", store: store, window: window)
            let libraryClosed = await waitFor {
                window.attachedSheet == nil && controller.credentialWindow != nil
            }
            testCredentials.reload()
            let editorEntry = testCredentials.all.first
            check(
                "Password editor saves a scoped HTTP login with a nondefault port",
                editorSaved && libraryClosed && editorEntry?.origin == editorOrigin
                    && editorEntry?.profileID == profileA
                    && editorEntry?.password.isEmpty == false)
            if let editorEntry { testCredentials.delete(editorEntry.id) }
            try checkCredentialEdits(
                testCredentials, file: vaultFile, service: service, site: site,
                profile: profileA, check: passed)
            try testCredentials.save(
                Credential(
                    host: vaultHost, username: "fixture-user", password: "fixture-secret",
                    origin: origin, profileID: profileA))
            testCredentials.reload()
            let candidate = testCredentials.candidates(for: site, profileID: profileA, manual: true).first
            check("Manual candidates survive disabling autofill", candidate?.username == "fixture-user")
            let formFound = await controller.probeLoginForm()
            var filled = false
            if let candidate { filled = await controller.fillCredential(candidate, target: target) }
            let fixtureFieldsMatch =
                "document.querySelector('#user')?.value === 'fixture-user'"
                + " && document.querySelector('#pass')?.value === 'fixture-secret'"
            let fieldsMatch = try await web.evaluateJavaScript(fixtureFieldsMatch) as? Bool
            check(
                "Vault fill writes both fields through the native value setter",
                formFound && filled && fieldsMatch == true)
            // Auto-fill runs on load, from the store's own vault.
            testCredentials.autofill = true
            try testCredentials.save(
                Credential(
                    host: vaultHost, username: "auto-user", password: "auto-secret",
                    origin: origin, profileID: profileA))
            _ = try await web.evaluateJavaScript(
                "document.querySelectorAll('input').forEach(i => i.value = '')")
            let ambiguous = await controller.autoFillLoginForm()
            check("Two matching accounts require a choice", !ambiguous)
            store.suggestCredentialFill()
            let oldPicker = store.credentialPicker
            store.suggestCredentialFill()
            let activePicker = store.credentialPicker
            if let oldPicker, let choice = oldPicker.credentials.first {
                store.dismissCredentialPicker(oldPicker)
                store.fillCredential(choice, from: oldPicker)
            }
            check(
                "An out-of-date account picker cannot fill or dismiss the current choice",
                oldPicker != nil && activePicker != nil && oldPicker?.id != activePicker?.id
                    && store.credentialPicker?.id == activePicker?.id)
            if let activePicker { store.dismissCredentialPicker(activePicker) }
            if let candidate { testCredentials.delete(candidate.id) }
            try await navigation(controller) { controller.load(fixture + "/one") }
            var autoFilled = false
            for _ in 0..<25 {
                autoFilled =
                    try await web.evaluateJavaScript(
                        "document.querySelector('#user')?.value === 'auto-user'"
                            + " && document.querySelector('#pass')?.value === 'auto-secret'") as? Bool
                    ?? false
                if autoFilled { break }
                try await Task.sleep(nanoseconds: 120_000_000)
            }
            check("Load fills a saved login without a command", autoFilled)
            if let current = testCredentials.all.first {
                let stale = await controller.fillCredential(current, target: target)
                check("A request from before reload cannot fill the new document", !stale)
            }
            // A later load must not replace a value the user already typed.
            try await web.evaluateJavaScript(
                "(() => { const u = document.querySelector('#user');"
                    + " u.value = 'typed-user'; u.dispatchEvent(new Event('input', { bubbles: true })) })()")
            let declined = await controller.autoFillLoginForm() == false
            let stillTyped =
                try await web.evaluateJavaScript("document.querySelector('#user').value") as? String
            check("Auto-fill leaves a typed username alone", declined && stillTyped == "typed-user")
            if let savedAuto = store.credentials.all.first(where: { $0.username == "auto-user" }) {
                store.credentials.delete(savedAuto.id)
            }
            try await submitFixtureLogin(controller, username: "typed-user")
            let captured = await waitFor {
                store.pendingCredentialSaves[first.id]?.login.username == "typed-user"
            }
            check(
                "Submit followed by redirect offers the submitting form on its original tab",
                captured && testCredentials.all.isEmpty)
            guard let originalPrompt = store.pendingCredentialSaves[first.id],
                let otherID = store.open(fixture + "/one?second-login"), let otherTab = store.tab(otherID),
                let otherPage = store.controller(otherTab) as? WebController,
                await waitFor({ otherPage.web.title == "Fixture One" && otherPage.credentialWindow != nil })
            else { throw StateError.invalid("Second login fixture did not open") }
            try await submitFixtureLogin(otherPage, username: "second-user")
            let secondPrompt = store.pendingCredentialSaves[otherID]
            check(
                "Concurrent tabs keep independent pending logins",
                secondPrompt?.login.username == "second-user"
                    && store.pendingCredentialSaves[first.id] == originalPrompt)
            try store.acceptPendingCredentialSave(originalPrompt, from: otherPage)
            try store.acceptPendingCredentialSave(originalPrompt, from: controller)
            check("A prompt cannot save from another tab or its background page", testCredentials.all.isEmpty)
            try await navigation(otherPage) { otherPage.load(fixture + "/one?second-login") }
            try await submitFixtureLogin(otherPage, username: "revised-user")
            if let secondPrompt {
                store.dismissCredentialSave(secondPrompt)
                try store.acceptPendingCredentialSave(secondPrompt, from: otherPage)
            }
            check(
                "A stale prompt cannot dismiss or save a newer submission",
                store.pendingCredentialSaves[otherID]?.login.username == "revised-user"
                    && testCredentials.all.isEmpty)
            store.close(otherID)
            store.select(first.id)
            let returned = await waitFor { controller.credentialWindow != nil }
            check(
                "Closing the second tab clears only its own prompt",
                returned && store.pendingCredentialSaves[otherID] == nil
                    && store.pendingCredentialSaves[first.id] == originalPrompt)
            try store.acceptPendingCredentialSave(originalPrompt, from: controller)
            check(
                "Confirmed submit saves the scoped login",
                testCredentials.candidates(for: site, profileID: profileA, manual: false).first?.password
                    == "fixture-new")
            if let row = testCredentials.all.first { testCredentials.delete(row.id) }
            let healthy = try Data(contentsOf: vaultFile)
            let damaged = Data("invalid fixture".utf8)
            try damaged.write(to: vaultFile)
            testCredentials.reload()
            let rejected =
                (try? testCredentials.save(
                    Credential(
                        host: vaultHost, username: "test", password: "test",
                        origin: origin, profileID: profileA))) == nil
            let untouched = try Data(contentsOf: vaultFile) == damaged
            check(
                "Unreadable vault blocks mutation and keeps ciphertext intact",
                rejected && testCredentials.error != nil && testCredentials.all.isEmpty && untouched)
            try healthy.write(to: vaultFile)
            testCredentials.reload()
            check("Retrying a repaired vault clears the read error", testCredentials.error == nil)
            if site.host == "127.0.0.1", let port = pageURL.port {
                // Reach the same fixture through an HTTP origin outside the automatic fill allowlist.
                let manualOrigin = "http://[::ffff:7f00:1]:\(port)"
                let fixtureEntry = Credential(
                    host: "::ffff:127.0.0.1", username: "fixture-user",
                    password: "fixture-secret", origin: "http://[0:0:0:0:0:ffff:127.0.0.1]:\(port)",
                    profileID: profileA)
                try testCredentials.save(fixtureEntry)
                if let row = testCredentials.all.first(where: { $0.id == fixtureEntry.id }) {
                    defer { testCredentials.delete(row.id) }
                    try await navigation(controller) { controller.load(manualOrigin + "/one") }
                    let ready = await waitFor { controller.credentialTarget(manual: true) != nil }
                    let automatic = await controller.autoFillLoginForm()
                    let filledOnLoad = try await web.evaluateJavaScript(fixtureFieldsMatch) as? Bool
                    let dispatched = ready && store.perform(.fillPassword)
                    let used = await waitFor {
                        testCredentials.all.contains {
                            $0.id == row.id && $0.lastUsedAt != nil && $0.hasSameEdit(as: row)
                        }
                    }
                    let filledOnCommand = try await web.evaluateJavaScript(fixtureFieldsMatch) as? Bool
                    check(
                        "Remote HTTP requires a password command to fill the actual login form",
                        row.origin == manualOrigin && ready && !automatic && filledOnLoad == false
                            && dispatched && used && filledOnCommand == true)
                } else {
                    check("Remote HTTP login fixture can be saved", false)
                }
            }
            try await navigation(controller) { controller.load(fixture + "/one") }
            store.change { $0.setLocation(first.id, .pinned) }
            store.saveBoost(
                host: "127.0.0.1", css: "body { background-color: rgb(12, 34, 56) !important; }",
                enabled: true)
            try await Task.sleep(nanoseconds: 250_000_000)
            let background =
                try await controller.web.evaluateJavaScript("getComputedStyle(document.body).backgroundColor")
                as? String
            check("Boost CSS changes rendered document", background == "rgb(12, 34, 56)")
            store.saveBoost(
                host: "127.0.0.1", css: "body { --fixture: '</style><script>window.injected=1</script>'; }",
                enabled: true)
            try await Task.sleep(nanoseconds: 150_000_000)
            let injected = try await controller.web.evaluateJavaScript("Boolean(window.injected)") as? Bool
            check("Boost passes CSS as data", injected == false)
            let cookie = HTTPCookie(properties: [
                .domain: "127.0.0.1", .path: "/", .name: "arc_replica_isolation", .value: "profile-a",
                .expires: Date().addingTimeInterval(3600),
            ])!
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                store.dataStore(profileA).httpCookieStore.setCookie(cookie) { continuation.resume() }
            }
            var profileB = UUID()
            store.change { state in
                profileB = state.addProfile(name: "Integration Isolated")
                state.addSpace(title: "Isolated", profileID: profileB)
            }
            let aCookies = await cookies(store.dataStore(profileA))
            let bCookies = await cookies(store.dataStore(profileB))
            check(
                "Profile A owns its cookie",
                aCookies.contains { $0.name == cookie.name && $0.value == cookie.value })
            check("Profile B cookie isolation", !bCookies.contains { $0.name == cookie.name })
            store.open(fixture + "/one")
            let isolated = store.state.selectedTab!
            check(
                "The same URL in a different profile gets an independent tab",
                isolated.id != first.id && isolated.profileID == profileB
                    && store.tab(first.id)?.profileID == profileA)
            let isolatedController = (store.controller(isolated) as! WebController)
            try await navigation(isolatedController) { isolatedController.load(fixture + "/one") }
            _ = await waitFor {
                !isolatedController.web.isLoading && isolatedController.web.title == "Fixture One"
            }
            try await navigation(isolatedController) { isolatedController.load(fixture + "/username") }
            let usernameStep = await isolatedController.focusLoginField()
            let focusedUser =
                try await isolatedController.web.evaluateJavaScript("document.activeElement.id === 'user'")
                as? Bool
            check("Username-only step focuses the account field", usernameStep && focusedUser == true)
            try await navigation(isolatedController) {
                isolatedController.web.evaluateJavaScript("document.querySelector('#next').click()")
            }
            let nextStep = await isolatedController.focusLoginField()
            let nextPassword =
                try await isolatedController.web.evaluateJavaScript("document.activeElement.id === 'pass'")
                as? Bool
            check("Two-step login follows the new document", nextStep && nextPassword == true)
            try await navigation(isolatedController) { isolatedController.load(fixture + "/one") }
            check(
                "Separate WKWebsiteDataStore identifiers",
                isolatedController.web.configuration.websiteDataStore.identifier == profileB
                    && controller.web.configuration.websiteDataStore.identifier == nil)
            let fromPage = try await isolatedController.web.evaluateJavaScript("document.cookie") as? String
            check("Isolation visible inside actual webpage", fromPage?.contains(cookie.name) == false)
            store.open(fixture + "/two")
            let second = store.state.selectedTab!
            store.change {
                $0.select(isolated.id)
                $0.split(with: second.id)
            }
            let splitController = (store.controller(second) as! WebController)
            try await navigation(splitController) { splitController.load(fixture + "/two") }
            let splitReady = await waitFor {
                !isolatedController.web.isLoading && !splitController.web.isLoading
                    && isolatedController.web.title == "Fixture One"
                    && splitController.web.title == "Fixture Two" && store.state.secondaryTab?.id == second.id
            }
            check("Two live split panes", splitReady)
            check(
                "Split WKWebViews mounted in native window",
                isolatedController.web.window === window && splitController.web.window === window)
            let left = isolatedController.web.convert(.zero, to: nil).origin.x
            let right = splitController.web.convert(.zero, to: nil).origin.x
            let beforeSplitReuse = store.state.tabs.count
            window.makeFirstResponder(isolatedController.web)
            let reusedPane = store.open(fixture + "/two")
            let splitFocused = await waitFor {
                WebController.focused(in: window) === splitController
                    && store.state.selectedTab?.id == second.id
                    && isolatedController.web.window === window && splitController.web.window === window
            }
            check(
                "Reusing the right pane preserves split positions and transfers native keyboard focus",
                reusedPane == second.id && splitFocused && store.state.tabs.count == beforeSplitReuse
                    && store.state.secondaryTabID == isolated.id && left < right
                    && isolatedController.web.convert(.zero, to: nil).origin.x
                        < splitController.web.convert(.zero, to: nil).origin.x
            )
            isolatedController.restorePageFocus()
            check(
                "Password command targets the focused secondary split pane",
                store.passwordController === splitController)
            store.select(isolated.id)
            let selectedByID = await waitFor { WebController.focused(in: window) === isolatedController }
            check(
                "Selecting a split pane by ID also preserves order and focus",
                selectedByID && store.state.secondaryTabID == second.id
                    && isolatedController.web.convert(.zero, to: nil).origin.x
                        < splitController.web.convert(.zero, to: nil).origin.x
            )
            try await checkLateSplitFocus(
                left: isolatedController, right: splitController, fixture: fixture,
                window: window, store: store)
            check("Late left-pane navigation preserves both typed characters in the right field", true)
            store.change { $0.sidebarVisible = false }
            try await Task.sleep(nanoseconds: 150_000_000)
            check(
                "Sidebar collapse preserves live content",
                isolatedController.web.window === window && splitController.web.window === window)
            store.change { $0.sidebarVisible = true }
            store.close(second.id)
            check(
                "Close archives Today and repairs split",
                store.state.secondaryTabID == nil && store.state.archive.contains { $0.tab.id == second.id })
            await store.saveNow()
            let disk = try store.repository.load()
            check("Restart session round trip", disk == store.state)
            let files = FileManager.default.temporaryDirectory.appendingPathComponent(
                "arc-local-file-\(UUID())")
            let allowed = files.appendingPathComponent("allowed")
            try FileManager.default.createDirectory(at: allowed, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: files) }
            let document = allowed.appendingPathComponent("index.html")
            let outside = files.appendingPathComponent("outside.html")
            try Data("<!doctype html><title>Local Fixture</title><p>Local file tab</p>".utf8).write(
                to: document)
            try Data("<!doctype html><title>Outside Fixture</title>".utf8).write(to: outside)
            store.open(document.absoluteString)
            let local = (store.controller(store.state.selectedTab!) as! WebController)
            try await navigation(local) { local.load(document.absoluteString) }
            let localReady = await waitFor { !local.web.isLoading && local.web.title == "Local Fixture" }
            check("Original local-file tabs render in WebKit", localReady && local.web.url?.isFileURL == true)
            _ = try? await local.web.callAsyncJavaScript(
                "location.href = target", arguments: ["target": outside.absoluteString], in: nil,
                contentWorld: .page)
            try await Task.sleep(nanoseconds: 200_000_000)
            check("File page navigation stays within approved directory", local.web.url == document)
            try await checkAssetReloads(page: local, store: store, fixture: fixture, check: passed)
            try await navigation(local) { local.load(fixture + "/srcdoc-nonce") }
            let srcdocRan = await waitFor { local.web.title == "srcdoc-ran" }
            check("A nonced script inside srcdoc still runs under the parent nonce policy", srcdocRan)
            store.change { state in
                state.switchSpace(first.spaceID)
                state.select(first.id)
                state.secondaryTabID = nil
            }
            store.saveBoost(
                host: "127.0.0.1", css: "body { background-color: rgb(246, 244, 250); }", enabled: true)
            try await Task.sleep(nanoseconds: 300_000_000)
            if args.contains("--password-panel") {
                let current = store.controller(store.state.selectedTab!) as! WebController
                try await navigation(current) { current.load(fixture + "/one") }
                window.makeKeyAndOrderFront(nil)
                window.makeFirstResponder(current.web)
                _ = try await current.web.evaluateJavaScript(
                    """
                    window.fixtureSubmitted = false;
                    document.addEventListener('submit', event => { window.fixtureSubmitted = true; event.preventDefault(); });
                    document.querySelector('#pass').focus()
                    """)
                for usingShortcut in [false, true] {
                    let entry = usingShortcut ? "Default shortcut" : "Top-level 填充pass menu"
                    let opened = await openPasswordPanel(usingShortcut: usingShortcut, store: store)
                    check("\(entry) opens the macOS password chooser in the existing field", opened)
                    guard opened else { break }
                    // Dismiss from the fixture window without selecting or inspecting a system account.
                    NSApp.hide(nil)
                    _ = await waitFor { !passwordPanelVisible() }
                    NSApp.unhide(nil)
                    NSApp.activate(ignoringOtherApps: true)
                    window.makeKeyAndOrderFront(nil)
                    let dismissed = await waitFor { window.isKeyWindow && !passwordPanelVisible() }
                    let intact =
                        try await current.web.evaluateJavaScript(
                            """
                            document.activeElement.id === 'pass' && document.querySelector('#pass').value === '' &&
                            document.querySelector('#user').value === '' && window.fixtureSubmitted === false
                            """) as? Bool
                    check(
                        "\(entry) dismissal preserves the focused field without filling or submitting",
                        dismissed && intact == true)
                    guard dismissed && intact == true else { break }
                }
            }
        } catch {
            if let failure = error as? RecordedCheckFailure {
                check(
                    failure.name, false, expected: failure.expected, observed: failure.observed,
                    error: failure.error)
            } else {
                check("Integration exception", false, error: error.localizedDescription)
            }
            probe = await InterfaceProbe.snapshot(store: store, window: window)
            if workspaceStage != nil, store.library != nil {
                store.library = nil
                _ = await waitFor { window.attachedSheet == nil }
            }
        }
        if probe == nil, checks.contains(where: { ($0["passed"] as? Bool) != true }) {
            probe = await InterfaceProbe.snapshot(store: store, window: window)
        }
    }
}

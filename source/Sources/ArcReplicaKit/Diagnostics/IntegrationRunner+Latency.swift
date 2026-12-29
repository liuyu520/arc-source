import AppKit
import ArcReplicaCore
import Combine
import WebKit

extension IntegrationRunner {
    private static var sidebarTabs: Bool { CommandLine.arguments.contains("--sidebar-tabs") }

    private static let tabsPerSpace = max(2, Int(ArcReplicaApplication.argument("--tabs-per-space") ?? "") ?? 50)

    private static func latencyPage(_ fixture: String, _ space: Int, _ tab: Int, pageInput: Bool) -> String {
        fixture + "/one?latency=\(space)-\(tab)" + (pageInput ? "&page-input" : "")
    }

    static func seedLatencySession(store: BrowserStore, fixture: String, pageInput: Bool) async throws {
        let spaces = Array(store.state.spaces.prefix(2))
        guard spaces.count == 2 else { throw StateError.invalid("Benchmark needs two fixture Spaces") }
        let seeded = store.change { state in
            for (index, space) in spaces.enumerated() {
                for number in 0..<tabsPerSpace {
                    let url = latencyPage(fixture, index, number, pageInput: pageInput)
                    var tab = BrowserTab(spaceID: space.id, profileID: space.profileID,
                                         title: "Reading \(index)-\(number)", url: url)
                    // Keep the two visible rows identifiable after their documents set a title.
                    if sidebarTabs && number >= tabsPerSpace - 2 { tab.customTitle = tab.title }
                    state.tabs.append(tab)
                    if number == (sidebarTabs ? tabsPerSpace - 2 : 0) { state.select(tab.id) }
                }
            }
            state.switchSpace(spaces[0].id)
            state.history = (0..<1000).map { i in
                HistoryEntry(profileID: spaces[0].profileID,
                             url: fixture + (i == 0 ? "/one?benchneedle" : "/one?history=\(i)"),
                             title: i == 0 ? "Benchmark history match" : "Past visit \(i)", visitedAt: Date())
            }
        }
        guard seeded, await store.saveNow() else { throw StateError.invalid("Could not save the benchmark session") }
    }

    static func measureWorkspaceLatency(store: BrowserStore, window: NSWindow, fixture: String, pageInput: Bool) async throws
        -> [[String: Any]]
    {
        let switchOnLaunch = pageInput && CommandLine.arguments.contains("--switch-on-launch")
        let readiness: Duration = .seconds(15)
        let spaces = Array(store.state.spaces.prefix(2))
        guard spaces.count == 2, store.state.tabs.count == 2 * tabsPerSpace,
            let launch = ProcessInfo.processInfo.environment["ARC_REPLICA_LAUNCH_TIME"].flatMap(Double.init)
        else { throw StateError.invalid("Missing benchmark session or process launch time") }
        guard await waitFor(timeout: readiness, { window.isKeyWindow && (pageInput || store.cachedActiveController?.url != nil) })
        else { throw StateError.invalid("Benchmark window was not ready (key=\(window.isKeyWindow))") }
        let probes: [(Int, UInt16, String)] = [
            (NSRightArrowFunctionKey, 124, "ArrowRight"), (NSLeftArrowFunctionKey, 123, "ArrowLeft"),
            (NSDownArrowFunctionKey, 125, "ArrowDown"), (NSUpArrowFunctionKey, 126, "ArrowUp"),
        ]
        var samples: [[String: Any]] = []
        let targets = try (0..<2).map { index in
            let spaceIndex = sidebarTabs ? 0 : index
            let address = latencyPage(fixture, spaceIndex, sidebarTabs ? tabsPerSpace - 2 + index : 0, pageInput: pageInput)
            let space = spaces[spaceIndex]
            guard let tab = store.state.tabs.first(where: { $0.spaceID == space.id && $0.url == address }) else {
                throw StateError.invalid("Missing benchmark tab at \(address)")
            }
            return (space: space, tab: tab, label: sidebarTabs ? tab.title : "切换到 " + space.title)
        }
        func focusedPage(_ index: Int) async throws -> WebController {
            let target = targets[index]
            let address = target.tab.url
            guard await waitFor(poll: .milliseconds(2), timeout: readiness, {
                guard let page = store.cachedActiveController as? WebController else { return false }
                return store.state.currentSpaceID == target.space.id && page.id == target.tab.id && page.web.window === window
                    && !page.web.isHiddenOrHasHiddenAncestor && page.web.url?.absoluteString == address
                    && (pageInput || !page.web.isLoading) && WebController.focused(in: window) === page
            }), let page = store.cachedActiveController as? WebController else {
                let web = (store.cachedActiveController as? WebController)?.web
                let responder = window.firstResponder.map { String(describing: type(of: $0)) } ?? "none"
                throw StateError.invalid("\(target.label) not ready (mounted=\(web?.window === window), "
                    + "address=\(web?.url?.absoluteString == address), responder=\(responder))")
            }
            return page
        }
        var notes = ["", ""]
        func typeInPage(_ page: WebController, index: Int, alreadyQueued: Bool = false) async throws -> TimeInterval {
            guard await waitForDocument("document.activeElement?.id === 'note'", in: page.web, timeout: readiness) else {
                throw StateError.invalid("The note field did not have focus in \(targets[index].label)")
            }
            if !alreadyQueued { RuntimeUIRunner.sendKey("x", code: 7, to: window) }
            notes[index] += "x"
            let expected = notes[index]
            guard await waitForDocument(
                "document.activeElement?.value === '\(expected)' && document.activeElement.dataset.typed === '\(expected)'",
                in: page.web, timeout: readiness),
                let received = try await page.web.evaluateJavaScript("Number(document.activeElement.dataset.inputAt)") as? Double,
                received.isFinite && received > 0
            else { throw StateError.invalid("The note in \(targets[index].label) did not receive the expected text") }
            return received / 1000
        }
        if pageInput && !switchOnLaunch {
            let received = try await typeInPage(focusedPage(0), index: 0)
            samples.append(["metric": "launch_to_page_input", "mode": "cold",
                            "ms": (received - launch) * 1000])
        }
        for (i, (character, code, key)) in probes.enumerated() {
            let mode = i == 0 ? "cold" : "warm"
            var start = ProcessInfo.processInfo.systemUptime
            func elapsed() -> Double { (ProcessInfo.processInfo.systemUptime - start) * 1000 }
            func record(_ metric: String, milestones: [String: Double] = [:]) {
                var sample: [String: Any] = ["metric": metric, "mode": mode, "ms": elapsed()]
                if !milestones.isEmpty { sample["milestones_ms"] = milestones }
                samples.append(sample)
            }
            if !pageInput {
                guard let candidate = store.state.history.first(where: { $0.title == "Benchmark history match" }) else {
                    throw StateError.invalid("Benchmark history candidate was not persisted")
                }
                let candidateID = "command-result-history-" + candidate.id.uuidString
                guard RuntimeUIRunner.performCommandKey("t"),
                    await waitFor(poll: .milliseconds(2), { RuntimeUIRunner.paletteEditor(in: window)?.string == "" }),
                    let editor = RuntimeUIRunner.paletteEditor(in: window)
                else { throw StateError.invalid("Command-T did not focus the command field") }
                record("command_to_editor")
                if i == 0 {
                    samples.append(["metric": "launch_to_editor", "mode": mode,
                                    "ms": (Date().timeIntervalSince1970 - launch) * 1000])
                }
                start = ProcessInfo.processInfo.systemUptime
                editor.insertText("benchneedle", replacementRange: editor.selectedRange())
                let inserted = elapsed()
                var lookupTime = 0.0
                var lastLookup = 0.0
                guard await waitFor(poll: .milliseconds(2), {
                    lastLookup = elapsed()
                    let found = RuntimeUIRunner.control(candidateID, role: .button, in: window) != nil
                    lookupTime += elapsed() - lastLookup
                    return found
                }) else { throw StateError.invalid("The expected history candidate never appeared") }
                record("input_to_candidate", milestones: [
                    "insert_returned": inserted, "last_lookup_started": lastLookup, "lookup_total": lookupTime,
                ])
                RuntimeUIRunner.sendKey("\u{1b}", code: 53, to: window)
                guard await waitFor({ store.palette == nil }) else { throw StateError.invalid("Palette stayed open") }
            }

            let index = i.isMultiple(of: 2) ? 1 : 0
            let target = targets[index]
            func selected(_ state: BrowserState) -> Bool {
                state.currentSpaceID == target.space.id && state.selectedTabs[target.space.id.uuidString] == target.tab.id
            }
            var clickPoint: NSPoint?
            guard await waitFor(poll: .milliseconds(5), timeout: readiness, {
                clickPoint = RuntimeUIRunner.hittableButtonPoint(target.label, in: window)
                return clickPoint != nil
            }), let point = clickPoint else {
                throw StateError.invalid("Could not hit the sidebar button for \(target.label)")
            }
            var milestones: [String: Double] = [:]
            let monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                if event.window === window && event.locationInWindow == point {
                    milestones["mouse_down_received"] = elapsed()
                }
                return event
            }
            let selection = store.$state.first(where: selected).sink { _ in
                milestones["selection_published"] = elapsed()
            }
            defer {
                if let monitor { NSEvent.removeMonitor(monitor) }
                selection.cancel()
            }
            start = ProcessInfo.processInfo.systemUptime
            let clickTime = Date().timeIntervalSince1970
            try postClick(at: point, in: window)
            let immediate = sidebarTabs && i > 0 && CommandLine.arguments.contains("--immediate-input")
            if immediate { RuntimeUIRunner.sendKey("x", code: 7, to: window, queued: true) }
            guard await waitFor(poll: .milliseconds(2), { selected(store.state) }) else {
                throw StateError.invalid("Click did not select \(target.label) at sample \(i)")
            }
            milestones[sidebarTabs ? "tab_selected" : "space_selected"] = elapsed()
            let page = try await focusedPage(index)
            milestones["document_focused"] = elapsed()
            if pageInput {
                let received = try await typeInPage(page, index: index, alreadyQueued: immediate)
                if switchOnLaunch {
                    return [["metric": "launch_then_space_to_page_input", "mode": "cold", "ms": (received - launch) * 1000,
                             "launch_to_click_ms": (clickTime - launch) * 1000, "milestones_ms": milestones]]
                }
                samples.append(["metric": sidebarTabs ? "sidebar_tab_to_page_input" : "space_to_page_input", "mode": mode,
                                "ms": (received - clickTime) * 1000, "milestones_ms": milestones])
                continue
            }
            RuntimeUIRunner.sendKey(String(UnicodeScalar(character)!), code: code, to: window)
            guard await waitForDocument("document.documentElement.dataset.lastKey === '\(key)'", in: page.web)
            else { throw StateError.invalid("Target Space did not receive the keyboard event at sample \(i)") }
            record("space_to_interactive_page", milestones: milestones)
        }
        return samples
    }
}

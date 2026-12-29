import ArcReplicaCore
import SwiftUI
import WebKit

extension RuntimeUIRunner {
    static func checkWebsiteCurl(
        store: BrowserStore, window: NSWindow, output: URL, record: (ArcVerificationCheck) -> Void
    ) async throws {
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        let address = "http://127.0.0.1:\(port)/curl/page"
        guard let id = store.open(address), let tab = store.tab(id),
            let page = store.controller(tab) as? WebController, let root = window.contentView
        else { throw StateError.invalid("Missing automation fixture tab") }
        page.renderView.frame = root.bounds
        root.addSubview(page.renderView)
        guard await IntegrationRunner.waitFor(timeout: .seconds(10), {
            page.websiteAutomationAddress == address && page.web.title == "Automation" && !page.web.isLoading
        }) else { throw StateError.invalid("Loopback automation fixture did not load") }
        check("Automation uses a hidden page and a disposable WebKit store",
            !window.isVisible && !page.web.configuration.websiteDataStore.isPersistent)
        let command = #"""
            curl '/curl/edit' \
              -H 'Cookie: session=stale' -b 'session=alsoStale' \
              -H 'X-Fixture: 研发' --json '{"value":"一"}'
            """#
        guard store.perform(.websiteAutomation), let target = store.websiteAutomation else {
            throw StateError.invalid("Website automation command was unavailable")
        }
        let editor = NSHostingView(rootView: WebsiteAutomationEditor(store: store, target: target).background(.background))
        editor.frame = NSRect(x: 0, y: 0, width: 612, height: 600)
        root.addSubview(editor)
        editor.layoutSubtreeIfNeeded()
        // Hidden SwiftUI windows have no AX button tree. Use the same draft actions as the buttons
        // and enter the pasted command in the actual embedded AppKit editor.
        target.add(.curl)
        let found = await IntegrationRunner.waitFor {
            editor.layoutSubtreeIfNeeded()
            return firstMatch(in: editor) { $0 as? NSTextView } != nil
        }
        if found, let input = firstMatch(in: editor, { $0 as? NSTextView }) {
            input.insertText(command, replacementRange: NSRange(location: 0, length: (input.string as NSString).length))
        }
        let entered = await IntegrationRunner.waitFor { target.preparedRule != nil }
        check("The native cURL editor accepts multiline input and makes revisit opt-in",
            found && entered && target.rows.count == 1 && !target.onVisit)
        // Drive presentation through the draft while detached. AppKit must not order a sheet on screen.
        editor.removeFromSuperview()
        target.save(run: true, in: store)
        let ran = await IntegrationRunner.waitFor(timeout: .seconds(5)) {
            target.execution == nil && target.responses.values.first?.preview == "updated"
        }
        check("Manual execution presents the plain text response without reformatting it",
            ran && target.presentedResponse?.id == target.rows.first?.id && target.responses.values.first?.formattedJSON == nil)
        target.presentedResponse = nil
        root.addSubview(editor)
        let saved = page.websiteFillRule(at: address)
        var result = ArcVerificationCheck(
            name: "Save and Run removes pasted cookies and returns a response to the editor",
            passed: ran && saved?.steps.count == 1 && saved?.onVisit == false
                && saved?.steps.first?.action == .curl && saved?.steps.first?.target.contains("stale") == false)
        // Render only synthetic content in the hidden host.
        func capture(_ view: NSView, as filename: String) throws -> [String] {
            view.layoutSubtreeIfNeeded()
            view.setFrameSize(view.fittingSize)
            view.layoutSubtreeIfNeeded()
            guard let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return [] }
            view.cacheDisplay(in: view.bounds, to: image)
            guard let png = image.representation(using: .png, properties: [:]) else { return [] }
            try png.write(to: output.deletingLastPathComponent().appendingPathComponent(filename))
            return [filename]
        }
        func captureResponse(_ draft: WebsiteAutomationTarget, as filename: String) throws -> [String] {
            guard let row = draft.presentedResponse else { return [] }
            let sheet = NSHostingView(rootView: WebsiteCurlResults(target: draft, selectedID: row.id).background(.background))
            root.addSubview(sheet)
            defer { sheet.removeFromSuperview() }
            return try capture(sheet, as: filename)
        }
        result.artifacts = try capture(editor, as: "editor.png")
        record(result)
        editor.removeFromSuperview()
        store.websiteAutomation = nil

        func step(_ command: String) -> WebsiteFillRule.Step { .init(.curl, target: command) }
        func install(_ steps: [WebsiteFillRule.Step], onVisit: Bool = false) -> WebsiteFillRule {
            let rule = WebsiteFillRule(steps: steps, onVisit: onVisit)
            store.change { state in
                guard let i = state.profiles.firstIndex(where: { $0.id == tab.profileID }) else { return }
                state.profiles[i].websiteFillRules = [address: rule]
            }
            return rule
        }
        guard store.perform(.websiteAutomation), let reopened = store.websiteAutomation else {
            throw StateError.invalid("Could not reopen the saved workflow")
        }
        let restored = reopened.preparedRule == saved && reopened.responses.isEmpty && reopened.presentedResponse == nil
        reopened.rows[0].step = step("curl /curl/unexpected")
        reopened.save(run: false, in: store)
        check("Reopening omits responses and Save Only replaces the rule without sending it",
            restored && store.websiteAutomation == nil && page.websiteFillRule(at: address)?.steps == [step("curl /curl/unexpected")]
                && !server.seen("/curl/unexpected"))
        var reply: WebController.WebsiteCurlResponse?
        let second = await page.performWebsiteStep(step("curl /curl/check"), at: address, automatic: false) { reply = $0 }
        let hidden = await IntegrationRunner.waitForDocument("!document.cookie.includes('session=')", in: page.web)
        check("Real POST uses live HttpOnly cookies, header bytes and JSON and accepts a rotated session",
            second == .done && reply?.preview == "rotated" && hidden
                && server.recordedPaths().filter { $0 == "/curl/edit" }.count == 1)

        guard store.perform(.websiteAutomation), let switches = store.websiteAutomation else {
            throw StateError.invalid("Could not open the step switches")
        }
        let paused: [WebsiteFillRule.Step] = [
            .init(.fill, target: "key", text: "skipped", isEnabled: false),
            .init(.click, target: "确认", isEnabled: false),
            .init(.curl, target: "curl /curl/json", isEnabled: false),
            .init(.waitForElement, target: "[", isEnabled: false),
        ]
        switches.rows = paused.map { .init(step: $0) }
        switches.onVisit = true
        switches.save(run: false, in: store)
        page.resetWebsiteAutomation()
        page.scheduleWebsiteAutomation()
        let inactive = page.websiteAutomationTask == nil && page.websiteFillRule(at: address)?.hasEnabledSteps == false
        guard store.perform(.websiteAutomation), let resumed = store.websiteAutomation else {
            throw StateError.invalid("Could not reopen paused steps")
        }
        let preserved = resumed.rows.map(\.step) == paused && resumed.onVisit && !resumed.hasEnabledCurl
        resumed.rows[2].step.isEnabled = true
        let mixed = NSHostingView(rootView: WebsiteAutomationEditor(store: store, target: resumed).background(.background))
        mixed.frame = editor.frame
        root.addSubview(mixed)
        _ = await IntegrationRunner.waitFor {
            mixed.layoutSubtreeIfNeeded()
            return mixed.fittingSize.height > 500
        }
        let artifacts = try capture(mixed, as: "switches.png")
        mixed.removeFromSuperview()
        resumed.save(run: true, in: store)
        let resumedRun = await IntegrationRunner.waitFor { resumed.execution == nil && resumed.presentedResponse != nil }
        let untouched = await IntegrationRunner.waitForDocument("window.clicks === 0 && key.value === ''", in: page.web)
        var switchCheck = ArcVerificationCheck(
            name: "All paused steps survive reopening without scheduling a visit, and only the resumed step runs",
            passed: inactive && preserved && resumed.hasEnabledCurl && resumedRun && untouched
                && resumed.runningIndex == 2 && resumed.presentedResponse?.id == resumed.rows[2].id
                && resumed.feedback?.contains("已完成 1 步") == true
                && server.recordedPaths().filter { $0 == "/curl/json" }.count == 1)
        switchCheck.artifacts = try artifacts + captureResponse(resumed, as: "resumed.png")
        record(switchCheck)
        store.websiteAutomation = nil

        let visits = install(paused + [
            .init(.fill, target: "key", text: "ready"), step("curl /curl/check"),
            .init(.click, target: "确认"), .init(.waitForElement, target: "#result"),
        ], onVisit: true)
        _ = await invokeWebScript(on: page.web, "location.hash = 'away'", contentWorld: .page)
        _ = await IntegrationRunner.waitFor { page.websiteAutomationAddress != address && page.scheduledAutomationAddress == nil }
        _ = await invokeWebScript(on: page.web, "history.back()", contentWorld: .page)
        let visited = await IntegrationRunner.waitFor {
            page.scheduledAutomationAddress == address && page.websiteAutomationTask != nil
        }
        let visitFailure = await page.websiteAutomationTask?.value
        page.scheduleWebsiteAutomation()
        let clicked = await IntegrationRunner.waitForDocument("window.clicks === 1 && key.value === 'ready'", in: page.web)
        check("Revisit skips every paused action and executes enabled steps only once",
            visited && visitFailure == nil && clicked && page.websiteFillRule(at: address) == visits
                && server.recordedPaths().filter { $0 == "/curl/check" }.count == 2
                && server.recordedPaths().filter { $0 == "/curl/json" }.count == 1)

        guard store.perform(.websiteAutomation), let multi = store.websiteAutomation else {
            throw StateError.invalid("Could not open the multi-request workflow")
        }
        multi.rows = ["json", "empty", "unexpected", "error", "unexpected"].map { .init(step: step("curl /curl/\($0)")) }
        multi.rows[2].step.isEnabled = false
        multi.save(run: true, in: store)
        let finished = await IntegrationRunner.waitFor { multi.execution == nil && multi.presentedResponse != nil }
        let json = multi.responses[multi.rows[0].id]
        let empty = multi.responses[multi.rows[1].id]
        let error = multi.responses[multi.rows[3].id]
        check("JSON arrays are indented without modifying the original, and empty responses have no JSON preview",
            json?.preview == #"[{"value":"一"}]"# && json?.formattedJSON?.contains("\n") == true
                && empty?.status == 204 && empty?.preview == "" && empty?.formattedJSON == nil)
        var dialog = ArcVerificationCheck(
            name: "The result sheet selects the HTTP error and retains earlier responses without retrying",
            passed: finished && multi.presentedResponse?.id == multi.rows[3].id && multi.responses.count == 3
                && error?.status == 409 && error?.formattedJSON?.contains("\n") == true
                && multi.feedback?.contains("第 4 步") == true && multi.feedback?.contains("HTTP 409") == true
                && server.recordedPaths().filter { $0 == "/curl/error" }.count == 1 && !server.seen("/curl/unexpected"))
        dialog.artifacts = try captureResponse(multi, as: "response.png")
        record(dialog)
        multi.rows.removeLast()
        check("Editing a step clears the result sheet and previews", multi.presentedResponse == nil && multi.responses.isEmpty)
        store.websiteAutomation = nil
        let stale = await page.performWebsiteStep(
            step("curl /curl/unexpected"), at: address, automatic: true, document: "wrong-document")
        let blocked = await page.performWebsiteStep(step("curl -L /curl/redirect"), at: address, automatic: true)
        let invalid = install([step("curl /curl/unexpected"), step("curl https://different.example.test/api")])
        let preflight = await page.runWebsiteAutomation(invalid, at: address).value
        check("Document replacement, cross-origin redirects and invalid later steps cannot send a request",
            stale == .unavailable && blocked == .requestFailed && preflight?.index == 1
                && server.seen("/curl/redirect") && !server.seen("/curl/unexpected"))
        let large = await page.performWebsiteStep(step("curl /curl/large"), at: address, automatic: false) { reply = $0 }
        check("The manual response preview is bounded", large == .done && reply?.truncated == true
            && reply?.preview.utf8.count == 8192)
        typealias Response = WebController.WebsiteCurlResponse
        check("Malformed JSON and truncated JSON prefixes stay verbatim",
            Response(status: 200, preview: "{invalid}", truncated: false).formattedJSON == nil
                && Response(status: 200, preview: "[1,2]", truncated: true).formattedJSON == nil)
        let slow = install([step("curl /curl/slow"), step("curl /curl/unexpected")])
        let running = page.runWebsiteAutomation(slow, at: address)
        let started = await IntegrationRunner.waitFor { server.seen("/curl/slow") }
        let start = ContinuousClock.now
        running.cancel()
        let cancelled = await running.value
        check("Stop aborts an in-flight request and suppresses subsequent steps",
            started && cancelled?.reason == .unavailable && start.duration(to: .now) < .seconds(2)
                && !server.seen("/curl/unexpected"))
        try await checkWebsiteWorkflows(store: store, page: page, address: address, check: check)
    }
}

extension GapProbeServer {
    static func automationReply(path: String, header: String, body: Data) -> (status: String, headers: String, body: String) {
        func cookie(_ value: String) -> String { "Set-Cookie: session=\(value); Path=/curl; HttpOnly; SameSite=Lax\r\n" }
        let fields = header.lowercased().components(separatedBy: "\r\n")
        switch path {
        case "/curl/page":
            return ("200 OK", cookie("first") + "Set-Cookie: excluded=yes; Path=/other\r\n", """
                <!doctype html><meta charset="utf-8"><title>Automation</title>
                <label>key<input id="key"></label><button onclick="clicks++;result.hidden=false">确认</button>
                <div id="result" hidden>OK</div>
                <script>window.clicks=0;window.fetch=()=>{throw Error('page fetch must not run')}</script>
                """)
        case "/curl/edit":
            guard header.hasPrefix("POST "), fields.contains("cookie: session=first"),
                fields.contains("x-fixture: 研发"), fields.contains("content-type: application/json"),
                String(decoding: body, as: UTF8.self) == #"{"value":"一"}"#
            else { return ("400 Bad Request", "", "invalid") }
            return ("200 OK", cookie("second"), "updated")
        case "/curl/check":
            return fields.contains("cookie: session=second") ? ("200 OK", "", "rotated") : ("401 Unauthorized", "", "")
        case "/curl/redirect":
            let host = fields.first(where: { $0.hasPrefix("host: ") })?.dropFirst(6) ?? ""
            let port = host.split(separator: ":").last.flatMap { UInt16($0) } ?? 0
            return ("302 Found", "Location: http://localhost:\(port)/curl/unexpected\r\n", "")
        case "/curl/large": return ("200 OK", "", String(repeating: "x", count: 9000))
        case "/curl/json": return ("200 OK", "", #"[{"value":"一"}]"#)
        case "/curl/empty": return ("204 No Content", "", "")
        case "/curl/error": return ("409 Conflict", "", #"{"error":{"code":"conflict","message":"记录已更新"}}"#)
        default: return ("200 OK", "", "ok")
        }
    }
}

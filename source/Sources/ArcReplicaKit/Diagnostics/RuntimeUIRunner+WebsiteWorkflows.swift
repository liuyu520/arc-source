import ArcReplicaCore
import SwiftUI
import WebKit

extension RuntimeUIRunner {
    static func checkWebsiteWorkflows(store: BrowserStore, page: WebController, address: String,
                                      check: (String, Bool) -> Void) async throws {
        typealias Step = WebsiteFillRule.Step
        let profile = page.profileID
        func install(_ rule: WebsiteFillRule) throws {
            let old = store.readIndex.profiles[profile]?.websiteFillRules?[address]
            guard store.saveWebsiteRule(profile: profile, key: address, expected: old, rule: rule) else {
                throw StateError.invalid("Could not install fixture workflow")
            }
        }
        func js(_ script: String) async {
            _ = await invokeWebScript(on: page.web, script, contentWorld: .page)
        }
        let fill = Step(.fill, target: "key", text: "saved")
        let click = Step(.click, target: "确认")
        var rule = WebsiteFillRule(steps: [fill, click], onVisit: false)
        rule.name = "Fixture command"
        try install(rule)
        await js("""
            key.value = ''; window.clicks = 0; window.changes = 0;
            key.oninput = () => { if (++changes === 1) setTimeout(() => key.value = '', 40) };
            """)
        guard store.perform(.websiteAutomation), let inspection = store.websiteAutomation else {
            throw StateError.invalid("Missing inspection draft")
        }
        await inspection.inspect(in: store)
        let unchanged = await IntegrationRunner.waitForDocument("key.value === '' && clicks === 0 && changes === 0", in: page.web)
        check("Inspecting a page neither fills nor submits the draft",
              unchanged && inspection.feedback?.contains("检查通过") == true)
        store.websiteAutomation = nil
        let recovered = await page.runWebsiteAutomation(rule, at: address).value
        let delivered = await IntegrationRunner.waitForDocument(
            "key.value === 'saved' && changes === 2 && clicks === 1", in: page.web)
        let log = store.websiteHistory(profile, address).first
        check("A framework reset is refilled once before a single click and both steps are timed",
              recovered == nil && delivered && log?.steps.count == 2 && log?.steps.first?.elapsed ?? 0 > 0)
        await js("key.value=''; key.oninput = () => { key.value = '' }; clicks=0; changes=0")
        let reset = await page.runWebsiteAutomation(rule, at: address).value
        let protected = await IntegrationRunner.waitForDocument("clicks === 0", in: page.web)
        check("Repeated framework resets stop the workflow before submit and enter history",
              reset?.reason == .reset && protected && store.websiteRuns.first?.failure?.reason == .reset)
        await js("key.oninput = null; key.value=''")
        var variable = fill
        variable.useVariables = true
        variable.text = "{{step1.response.0.value}}"
        let broken = WebsiteFillRule(steps: [click, variable])
        try install(broken)
        let rejected = await page.runWebsiteAutomation(broken, at: address).value
        let notSubmitted = await IntegrationRunner.waitForDocument("clicks === 0", in: page.web)
        check("Invalid JSON references stop before earlier clicks", rejected?.reason == .variable && notSubmitted)
        let pipeline = WebsiteFillRule(steps: [.init(.curl, target: "curl /curl/json"), variable])
        guard let safePipeline = pipeline.prepared(at: address) else { throw StateError.invalid("Invalid test pipeline") }
        try install(safePipeline)
        let response = await page.runWebsiteAutomation(safePipeline, at: address).value
        let piped = await IntegrationRunner.waitForDocument("key.value === '一'", in: page.web)
        check("A JSON scalar goes to the next field without storing the expanded value",
              response == nil && piped && page.websiteFillRule(at: address)?.steps.last?.text == variable.text)
        await js("key.value = ''; key.disabled = true; setTimeout(() => key.disabled = false, 240)")
        try install(rule)
        let enabled = await page.runWebsiteAutomation(rule, at: address).value
        check("A disabled field becoming editable wakes the current step", enabled == nil)

        let manual = WebsiteRuleFile(address: address, rule: rule)
        let imported = try JSONDecoder().decode(WebsiteRuleFile.self, from: JSONEncoder().encode(manual))
        let review = imported.reviewedDraft(profile: profile)
        check("Imported workflows open as paused offline drafts without replacing an existing rule",
              review?.offline == true && review?.paused == true && review?.onVisit == false
                  && review?.savedRule == nil && page.websiteFillRule(at: address) == rule)
        let offline = WebsiteAutomationTarget(profileID: profile, key: address, address: address, original: rule)
        offline.name = "Renamed"
        let renamed = offline.persist(offline.preparedRule, in: store)
        let old = store.readIndex.profiles[profile]?.websiteRuleVersions?.first
        check("Offline edits use the same version history as on-page edits", renamed && old?.rule == rule)
        let restored = store.saveWebsiteRule(profile: profile, key: address, expected: offline.savedRule, rule: rule)
        check("Restoring an old version saves the replaced one", restored &&
              store.readIndex.profiles[profile]?.websiteRuleVersions?.first?.rule.name == "Renamed")

        await js("key.value=''; clicks=0")
        store.pauseWebsiteAutomation(true)
        let denied = await page.runWebsiteAutomation(rule, at: address).value
        check("Global pause rejects runs before the first action", denied?.reason == .paused)
        store.pauseWebsiteAutomation(false)
        rule.shortcut = 7
        try install(rule)
        let count = store.state.tabs.count
        guard let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.command, .option, .control],
            timestamp: 0, windowNumber: 0, context: nil, characters: "7", charactersIgnoringModifiers: "7",
            isARepeat: false, keyCode: 26) else { throw StateError.invalid("Could not create fixture shortcut") }
        check("A rule can be dispatched through its assigned keyboard shortcut", store.performWebsiteShortcut(event))
        let launched = await IntegrationRunner.waitFor {
            store.websiteRuns.first?.source == "快捷指令" && store.websiteAutomation == nil
        }
        let one = await IntegrationRunner.waitForDocument("clicks === 1 && key.value === 'saved'", in: page.web)
        check("A command reuses the current tab and runs the workflow exactly once",
              launched && one && store.state.tabs.count == count && store.activeWebController() === page)

        guard store.perform(.websiteAutomation), let draft = store.websiteAutomation else {
            throw StateError.invalid("Could not open the recording draft")
        }
        await js("""
            key.value = ''; document.querySelector('button').id='fixturebutton';
            const secret = document.createElement('input'); secret.id='otp'; secret.autocomplete='one-time-code';
            document.body.append(secret);
            """)
        await store.beginWebsiteRecording(draft)
        let recording = store.websiteRecording != nil
        await js("""
            otp.focus(); document.execCommand('insertText', false, '123456');
            key.focus(); document.execCommand('insertText', false, 'rec'); document.execCommand('insertText', false, 'ord');
            document.querySelector('button').click();
            """)
        try await IntegrationRunner.clickElement("fixturebutton", in: page)
        _ = await IntegrationRunner.waitForDocument("clicks >= 3", in: page.web)
        await store.finishWebsiteRecording(keep: true)
        let recorded = draft.rows.dropFirst(rule.steps.count).map(\.step)
        check("Recording coalesces trusted edits and clicks and ignores OTP and scripted clicks",
              recording && recorded == [.init(.fill, target: "key", text: "record"), click]
                && !draft.onVisit && store.websiteRecording == nil && page.websiteFillRule(at: address) == rule)
        store.websiteAutomation = nil

        // A second visit via the palette must not also trigger the automatic path.
        let nextAddress = address + "#command"
        var next = WebsiteFillRule(steps: [click])
        next.name = "New destination"
        guard store.saveWebsiteRule(profile: profile, key: nextAddress, expected: nil, rule: next) else {
            throw StateError.invalid("Could not save command target")
        }
        let palette = CommandPalette(store: store, mode: .newTab, initialQuery: "> New destination")
        let matches = palette.results
        let previousRuns = store.websiteHistory(profile, nextAddress).count
        matches.first?.action()
        if let newPage = store.activeWebController(), newPage !== page, let root = page.renderView.superview {
            newPage.renderView.frame = root.bounds
            root.addSubview(newPage.renderView)
        }
        let completed = await IntegrationRunner.waitFor(timeout: .seconds(8)) {
            store.websiteHistory(profile, nextAddress).first?.source == "快捷指令" && store.websiteAutomation == nil
        }
        if let active = store.activeWebController() { active.scheduleWebsiteAutomation() }
        let runs = store.websiteHistory(profile, nextAddress)
        check("Palette opens a new destination without double-running its on-visit action",
              matches.count == 1 && completed && runs.count == previousRuns + 1 && runs.first?.failure == nil
                && store.activeWebController()?.runningWebsiteID == nil)
    }
}

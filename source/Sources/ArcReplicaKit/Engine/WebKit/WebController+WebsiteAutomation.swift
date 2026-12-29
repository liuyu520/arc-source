import ArcReplicaCore
import WebKit

extension WebController {
    var websiteAutomationAddress: String? {
        guard !transient, !privateSession, !isDisposed, store?.owns(self) == true else { return nil }
        return WebsiteFillRule.address(for: web.url)
    }

    func websiteFillRule(at address: String) -> WebsiteFillRule? {
        guard let profile = store?.readIndex.profiles[profileID], let key = profile.websiteRuleKey(address) else { return nil }
        return profile.websiteFillRules?[key]
    }

    // Discovery and execution share the same documents, visibility checks and target names.
    static let websiteControls = #"""
        if (location.href !== new URL(address).href) return null;
        const clean = text => (text || '').trim().replace(/\s+/g, ' ').replace(/^[*\s]+|[\s*:：]+$/g, '');
        const visible = el => el.getClientRects().length && getComputedStyle(el).visibility === 'visible' &&
          !el.closest('[hidden], [inert], [aria-hidden="true" i]');
        const documents = [];
        function collectDocuments(doc) {
          documents.push(doc);
          for (const frame of doc.querySelectorAll('iframe')) {
            if (visible(frame) && frame.contentDocument) collectDocuments(frame.contentDocument);
          }
        }
        collectDocuments(document);
        function visibleMatches(selector) {
          return documents.flatMap(doc => Array.from(doc.querySelectorAll(selector)).filter(visible));
        }
        function editable(el) {
          return (el.localName === 'textarea' || (el.localName === 'input' && ['text','search'].includes(el.type))) &&
            !el.matches(':disabled, [readonly], [list], [aria-readonly="true" i]') &&
            !el.closest('[role="combobox"], [aria-haspopup="listbox"], .ant-select, .next-select, .el-select') &&
            !/(?:password|username|one-time-code|cc-)/i.test(el.autocomplete);
        }
        function captionFor(el) {
          // Some forms draw their caption beside a component without an HTML label.
          for (let node = el; node.parentElement; node = node.parentElement) {
            if (node.parentElement.querySelectorAll('input,select,textarea').length !== 1) break;
            const prev = node.previousElementSibling;
            if (prev && !prev.querySelector('button,input,select,textarea') && prev.textContent.length < 100) {
              const caption = clean(prev.textContent);
              if (caption) return caption;
            }
          }
          return '';
        }
        function controls() {
          const buttons = 'button, input:is([type=button i],[type=submit i],[type=reset i],[type=image i]), ' +
            'a[href], [role="button" i], [role="link" i]';
          const elements = action === 'fill' ? visibleMatches('input,textarea').filter(editable) :
            visibleMatches(buttons).filter(el => typeof el.click === 'function');
          return elements.map(el => {
            const labelledBy = (el.getAttribute('aria-labelledby') || '').split(/\s+/)
              .map(id => el.ownerDocument.getElementById(id)?.textContent || '').join(' ');
            const labels = Array.from(el.labels || [], label => label.textContent);
            const names = [labelledBy, el.getAttribute('aria-label'), ...labels];
            if (action === 'fill') names.push(el.name, captionFor(el), el.placeholder);
            else names.push(el.localName === 'input' ? (el.alt || el.value) : el.innerText, el.title, el.name);
            return {el, hints: [...new Set([...names, el.id].map(clean).filter(Boolean))]};
          });
        }
        function matches(target) {
          if (target.startsWith('css:')) {
            return visibleMatches(target.slice(4).trim()).filter(el =>
              action === 'fill' ? editable(el) : typeof el.click === 'function');
          }
          const key = clean(target).toLowerCase();
          return controls().filter(({hints}) => hints.some(h => h.toLowerCase() === key)).map(({el}) => el);
        }
        function choices() {
            const items = controls();
            const counts = new Map();
            for (const {hints} of items) {
              for (const key of new Set(hints.map(h => h.toLowerCase()))) counts.set(key, (counts.get(key) || 0) + 1);
            }
            return items.flatMap(({el, hints}, i) => {
              let target = hints.find(h => !h.startsWith('css:') && counts.get(h.toLowerCase()) === 1);
              if (!target) {
                const path = [];
                for (let node = el; node; node = node.parentElement) {
                  if (node.id) { path.unshift('#' + CSS.escape(node.id)); break; }
                  const peers = Array.from(node.parentElement?.children || [node])
                    .filter(sibling => sibling.localName === node.localName);
                  path.unshift(node.localName + (peers.length > 1 ? ':nth-of-type(' + (peers.indexOf(node)+1) + ')' : ''));
                }
                target = 'css: ' + path.join(' > ');
                if (matches(target).length !== 1) return [];
              }
              const name = hints[0] || (action === 'fill' ? '文本框' : '按钮或链接');
              return [{el, target, title: target === name ? name : name + '（第 ' + (i+1) + ' 个）'}];
            });
        }
        """# + "\n"

    struct WebsiteControlChoice: Identifiable {
        let id: String
        let title: String
    }

    func websiteControlChoices(for action: WebsiteFillRule.Step.Action, at address: String) async -> [WebsiteControlChoice] {
        await waitUntilLive()
        guard websiteAutomationAddress == address, action == .fill || action == .click else { return [] }
        let script = Self.websiteControls + #"""
            return choices().map(({target, title}) => ({target, title}));
            """#
        let raw = await invokeWebScript(
            on: web, script, arguments: ["address": address, "action": action.rawValue],
            contentWorld: .defaultClient)
        return (raw as? [[String: String]] ?? []).compactMap { row in
            guard let target = row["target"], let title = row["title"] else { return nil }
            return WebsiteControlChoice(id: target, title: title)
        }
    }

    enum WebsiteStepResult: String {
        case done, missing, disabled, ambiguous, occupied, invalid, unavailable, incomplete
        case httpFailure, requestFailed, timedOut, redirected
        case reset, variable, paused, cancelled, conflicted
    }

    struct WebsiteAutomationFailure {
        let index: Int
        let reason: WebsiteStepResult
    }

    func performWebsiteStep(
        _ step: WebsiteFillRule.Step, at address: String, automatic: Bool, document: String? = nil,
        captureResponse: Bool = false, verify: Bool = false, inspect: Bool = false,
        onResponse: (WebsiteCurlResponse) -> Void = { _ in }
    ) async -> WebsiteStepResult {
        guard step.isEnabled else { return .done }
        await waitUntilLive()
        guard websiteAutomationAddress == address, !Task.isCancelled else { return .unavailable }
        guard step.isConfigured else { return .incomplete }
        if step.action == .curl {
            guard let request = try? WebsiteCurlRequest(step.target, relativeTo: address) else { return .incomplete }
            if inspect { return .done }
            return await performWebsiteCurl(
                request, at: address, document: document, preview: !automatic || captureResponse, onResponse: onResponse)
        }
        let script = Self.websiteControls + #"""
            if (documentToken && window.arcCredentialDocument !== documentToken) return 'unavailable';
            let found;
            try {
              if (action === 'waitForElement') {
                const selector = target.startsWith('css:') ? target.slice(4).trim() : target;
                return visibleMatches(selector).length ? 'done' : 'missing';
              }
              found = matches(target);
            } catch { return 'invalid'; }
            if (!found.length) return 'missing';
            if (found.length !== 1) return 'ambiguous';
            const el = found[0];
            if (el.matches(':disabled') || el.closest('button:disabled, [aria-disabled="true" i]')) return 'disabled';
            if (action === 'click') {
              if (getComputedStyle(el).pointerEvents === 'none') return 'disabled';
              if (!inspect) el.click();
              return 'done';
            }
            if (inspect || el.value === text) return 'done';
            if (verify) return el.value ? 'occupied' : 'reset';
            if (automatic && el.value) return 'occupied';
            const win = el.ownerDocument.defaultView;
            const proto = el.localName === 'textarea' ? win.HTMLTextAreaElement.prototype : win.HTMLInputElement.prototype;
            Object.getOwnPropertyDescriptor(proto, 'value').set.call(el, text);
            for (const type of ['input','change']) el.dispatchEvent(new win.Event(type, {bubbles: true}));
            return 'done';
            """#
        let raw = await invokeWebScript(
            on: web, script, arguments: ["address": address, "action": step.action.rawValue,
                                "target": step.target.trimmingCharacters(in: .whitespacesAndNewlines),
                                "text": step.text, "automatic": automatic, "verify": verify, "inspect": inspect, "documentToken": document ?? ""],
            contentWorld: .defaultClient)
        return (raw as? String).flatMap(WebsiteStepResult.init(rawValue:)) ?? .unavailable
    }

    func resetWebsiteAutomation(keeping address: String? = nil) {
        websiteAutomationTask?.cancel()
        websiteAutomationTask = nil
        runningWebsiteID = nil
        scheduledAutomationAddress = address
        websiteClickMayNavigate = false
    }

    func scheduleWebsiteAutomation() {
        let address = websiteAutomationAddress
        guard let address, let store, let profile = store.readIndex.profiles[profileID] else {
            resetWebsiteAutomation()
            return
        }
        if store.websiteLaunch?.tab == id || store.websiteRecording?.page === self { return }
        guard address != scheduledAutomationAddress else { return }
        let keys = profile.websiteMatches(address)
        guard keys.count == 1, let key = keys.first, let rule = profile.websiteFillRules?[key] else {
            resetWebsiteAutomation()
            if keys.count > 1 {
                for key in keys { store.recordWebsiteRun(.skipped(profileID, key, .conflicted)) }
            }
            return
        }
        // A changing tracking parameter must not replay a submitted workflow on the same route.
        if let old = scheduledAutomationAddress, profile.websiteRuleKey(old) == key {
            resetWebsiteAutomation(keeping: address)
            return
        }
        guard rule.onVisit, rule.active, !rule.requiresManualRun, store.state.websiteAutomationPaused != true else {
            resetWebsiteAutomation()
            if rule.onVisit { store.recordWebsiteRun(.skipped(profileID, key, .paused)) }
            return
        }
        runWebsiteAutomation(rule, at: address)
    }

    // Observers only wake the Swift loop. A cancelled run can never click from a late JS callback.
    private func waitForWebsiteChange(_ milliseconds: Int) async {
        guard !Task.isCancelled else { return }
        await waitUntilLive()
        _ = await invokeWebScript(on: web, #"""
            return await new Promise(resolve => {
              const observer = new MutationObserver(finish);
              function finish() { observer.disconnect(); clearTimeout(timer); resolve(true); }
              const timer = setTimeout(finish, delay);
              for (const doc of [document, ...Array.from(document.querySelectorAll('iframe'), f => f.contentDocument)]) {
                if (doc) observer.observe(doc, {subtree:true, childList:true, attributes:true,
                  attributeFilter:['disabled','aria-disabled','hidden','inert','class','style','readonly','aria-hidden']});
              }
            });
            """#, arguments: ["delay": milliseconds], contentWorld: .defaultClient, timeout: 1.3)
    }

    @discardableResult func runWebsiteAutomation(
        _ rule: WebsiteFillRule, at address: String, editorID: UUID? = nil,
        input: String? = nil, clipboard: String? = nil, source: String? = nil,
        onResponse: @escaping (Int, WebsiteCurlResponse) -> Void = { _, _ in },
        onStep: @escaping (Int) -> Void = { _ in }
    ) -> Task<WebsiteAutomationFailure?, Never> {
        resetWebsiteAutomation(keeping: address)
        let key = store?.readIndex.profiles[profileID]?.websiteRuleKey(address) ?? address
        let automatic = editorID == nil
        let runID = UUID()
        runningWebsiteID = runID
        let task = Task { [weak self] () -> WebsiteAutomationFailure? in
            guard let self, let first = rule.steps.firstIndex(where: \.isEnabled) else { return nil }
            var run = WebsiteRun(profileID: profileID, key: key, source: source ?? (automatic ? "自动重访" : "手动运行"))
            defer {
                if runningWebsiteID == runID { runningWebsiteID = nil }
                store?.recordWebsiteRun(run)
            }
            func fail(_ index: Int, _ reason: WebsiteStepResult) -> WebsiteAutomationFailure {
                run.failure = .init(index: index, reason: Task.isCancelled ? .cancelled : reason)
                return .init(index: index, reason: reason)
            }
            @MainActor func valid() -> Bool {
                !Task.isCancelled && runningWebsiteID == runID && websiteAutomationAddress == address
                    && store?.state.websiteAutomationPaused != true && rule.active && websiteFillRule(at: address) == rule
                    && (editorID == nil || (store?.websiteAutomation?.id == editorID && store?.activeWebController() === self))
            }
            guard rule.active, store?.state.websiteAutomationPaused != true else { return fail(first, .paused) }
            await waitUntilLive()
            if let index = rule.steps.firstIndex(where: { $0.isEnabled && $0.prepared(for: address) == nil }) {
                return fail(index, .incomplete)
            }
            let templates = rule.templates
            let needsResponse = templates.contains { $0.contains("{{step") }
            var bodies: [Int: String] = [:]
            guard let url = URL(string: address), valid(),
                  let document = await invokeWebScript(on: web, "return window.arcCredentialDocument",
                                                        contentWorld: .defaultClient) as? String
            else { return fail(first, .unavailable) }
            if automatic && rule.requiresManualRun { return fail(first, .variable) }
            if let invalid = WebsiteVariables.invalidStep(in: rule, url: url, input: input, clipboard: clipboard) {
                return fail(invalid, .variable)
            }
            for (index, original) in rule.steps.enumerated() where original.isEnabled {
                guard valid() else { return fail(index, .unavailable) }
                onStep(index)
                var step = original
                let started = Date()
                if step.action == .fill, step.useVariables == true {
                    guard let text = WebsiteVariables.expand(step.text, url: url, input: input, clipboard: clipboard,
                                                             responses: bodies, now: run.date), !text.isEmpty
                    else { return fail(index, .variable) }
                    step.text = text
                }
                var result = WebsiteStepResult.missing
                var status: Int?
                var refilled = false
                let deadline = ContinuousClock.now + .seconds(21)
                var attempts = 0
                repeat {
                    if attempts > 0 {
                        await waitForWebsiteChange(attempts < 4 ? 250 : 850)
                        try? await Task.sleep(for: .milliseconds(25))
                    }
                    attempts += 1
                    guard valid() else { return fail(index, .unavailable) }
                    let previouslyClicked = websiteClickMayNavigate
                    if step.action == .click { websiteClickMayNavigate = true }
                    result = await performWebsiteStep(step, at: address, automatic: automatic || refilled,
                                                       document: document, captureResponse: needsResponse) { response in
                        status = response.status
                        if needsResponse, !response.truncated { bodies[index + 1] = response.preview }
                        if !automatic { onResponse(index, response) }
                    }
                    if step.action == .click, result != .done, !Task.isCancelled { websiteClickMayNavigate = previouslyClicked }
                    if result == .done && step.action == .fill {
                        try? await Task.sleep(for: .milliseconds(180))
                        guard valid() else { return fail(index, .unavailable) }
                        result = await performWebsiteStep(step, at: address, automatic: true, document: document, verify: true)
                        if !refilled && (result == .reset || result == .missing) {
                            refilled = true
                            result = .missing
                        } else if result == .missing { result = .reset }
                    }
                    if result != .missing && result != .disabled { break }
                } while ContinuousClock.now < deadline
                run.steps.append(.init(index: index, action: step.action, elapsed: Date().timeIntervalSince(started),
                                       result: result, status: status))
                if result != .done { return fail(index, result) }
            }
            return nil
        }
        websiteAutomationTask = task
        return task
    }
}

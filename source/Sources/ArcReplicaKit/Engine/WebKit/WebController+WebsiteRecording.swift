import ArcReplicaCore
import WebKit

@MainActor final class WebsiteRecording {
    let id = UUID()
    let page: WebController
    let address: String
    let draft: WebsiteAutomationTarget
    var timeout: Task<Void, Never>?

    init(_ page: WebController, draft: WebsiteAutomationTarget) {
        self.page = page
        self.address = draft.address
        self.draft = draft
    }
}

extension BrowserStore {
    func beginWebsiteRecording(_ draft: WebsiteAutomationTarget) async {
        guard websiteRecording == nil, draft.current(in: self), let page = draft.page,
              page.runningWebsiteID == nil, draft.execution == nil else { return }
        let recording = WebsiteRecording(page, draft: draft)
        let started = await page.startWebsiteRecorder(recording)
        guard started, draft.current(in: self), websiteRecording == nil else {
            page.discardWebsiteRecorder(recording)
            if draft.current(in: self) { draft.feedback = "无法开始录制，请等待页面加载完成。" }
            return
        }
        websiteRecording = recording
        websiteAutomation = nil
        recording.timeout = Task { [weak self, weak recording] in
            try? await Task.sleep(for: .seconds(300))
            guard !Task.isCancelled, let self, let recording, websiteRecording === recording else { return }
            await finishWebsiteRecording(keep: true)
        }
    }

    func cancelWebsiteRecording(on page: WebController) {
        guard let recording = websiteRecording, recording.page === page else { return }
        recording.timeout?.cancel()
        websiteRecording = nil
        page.discardWebsiteRecorder(recording)
    }

    func finishWebsiteRecording(keep: Bool) async {
        guard let recording = websiteRecording else { return }
        let page = recording.page
        let steps = await page.takeWebsiteRecording(recording)
        guard websiteRecording === recording else { return }
        cancelWebsiteRecording(on: page)
        guard activeWebController() === page, page.websiteAutomationAddress == recording.address else { return }
        let draft = recording.draft
        if keep, !steps.isEmpty {
            if draft.savedRule == nil && draft.rows.count == 1 &&
                (draft.rows[0].step.text.isEmpty || draft.preparedRule == URL(string: draft.address).flatMap(WebsiteFillRule.suggestion(for:))) {
                draft.rows.removeAll()
            }
            draft.rows += steps.map { .init(step: $0) }
            draft.onVisit = false
            draft.feedback = "已追加 \(steps.count) 步。请核对内容后保存，自动重访已关闭。"
        } else if keep {
            draft.feedback = "未录到可用操作。密码、验证码及无法唯一定位的控件会跳过。"
        }
        websiteAutomation = draft
    }
}

extension WebController {
    func startWebsiteRecorder(_ recording: WebsiteRecording) async -> Bool {
        await waitUntilLive()
        guard websiteAutomationAddress == recording.address else { return false }
        let script = Self.websiteControls + #"""
            if (window.arcRecorder) return false;
            const abort = new AbortController(), steps = [];
            const signal = abort.signal;
            const original = new WeakSet();
            for (const doc of documents) for (const el of doc.querySelectorAll('button,a,[role=button],input')) original.add(el);
            let previous;
            function record(event) {
              if (!event.isTrusted || signal.aborted || location.href !== new URL(address).href || steps.length >= 99) return;
              const input = event.type === 'input';
              const el = input ? event.target : event.target.closest('button,a[href],[role=button],[role=link],input[type=button],input[type=submit]');
              if (!el || (input && (!editable(el) || el.form?.querySelector('input[type=password]')))) return;
              action = input ? 'fill' : 'click';
              const choice = choices().find(c => c.el === el);
              if (!choice || choice.target.length > 512) return;
              if (input) {
                const hints = [el.id, el.name, el.placeholder, el.autocomplete, choice.title, choice.target,
                    el.getAttribute('aria-label'), ...Array.from(el.labels || [], l => l.textContent)].join(' ');
                if (/pass(word|code)?|secret|token|验证码|动态码|密码|口令|密钥|银行卡|身份证|安全码|otp|one.time|verification|captcha|cvv|cvc|credit.?card|card.?number|pin.?code|auth.?code/i.test(hints)
                    || el.value.length > 4096 || /^\d{4,8}$/.test(el.value.trim())) {
                  if (previous === el) { steps.pop(); previous = null; }
                  return;
                }
                if (previous === el) steps.pop();
                if (!el.value) { previous = null; return; }
              } else if (!original.has(el) && el.id) {
                const selector = '#' + CSS.escape(el.id);
                if (visibleMatches(selector).length === 1) steps.push({action:'waitForElement', target:selector, text:''});
              }
              steps.push({action, target:choice.target, text:input ? el.value : ''});
              previous = input ? el : null;
            }
            for (const doc of documents) for (const type of ['input','click']) {
              doc.addEventListener(type, record, {capture:true, signal});
            }
            const timer = setTimeout(() => abort.abort(), 300000);
            function stop() { clearTimeout(timer); abort.abort(); delete window.arcRecorder; return steps; }
            window.arcRecorder = {id, stop};
            window.addEventListener('pagehide', stop, {once:true, signal});
            return true;
            """#
        return await invokeWebScript(on: web, script, arguments: [
            "id": recording.id.uuidString, "address": recording.address, "action": "fill"
        ], contentWorld: .defaultClient) as? Bool == true
    }

    func discardWebsiteRecorder(_ recording: WebsiteRecording) {
        invokeWebScript(on: web, "if (window.arcRecorder?.id === id) window.arcRecorder.stop()",
                        arguments: ["id": recording.id.uuidString], contentWorld: .defaultClient) { _ in }
    }

    func takeWebsiteRecording(_ recording: WebsiteRecording) async -> [WebsiteFillRule.Step] {
        await waitUntilLive()
        let values = await invokeWebScript(on: web,
            "return window.arcRecorder?.id === id ? window.arcRecorder.stop() : []",
            arguments: ["id": recording.id.uuidString], contentWorld: .defaultClient)
        return (values as? [[String: String]] ?? []).compactMap { item in
            guard let action = WebsiteFillRule.Step.Action(rawValue: item["action"] ?? ""), action != .curl,
                  let target = item["target"], let text = item["text"] else { return nil }
            return WebsiteFillRule.Step(action, target: target, text: text).prepared(for: recording.address)
        }
    }
}

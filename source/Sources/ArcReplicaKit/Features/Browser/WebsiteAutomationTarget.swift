import ArcReplicaCore
import SwiftUI

/// One draft per open sheet. The page and address stay fixed even when a step navigates.
@MainActor final class WebsiteAutomationTarget: ObservableObject, Identifiable {
    let id = UUID()
    let page: WebController?
    let profileID: UUID
    let key: String
    @Published var address: String
    @Published var name: String
    @Published var scope: WebsiteFillRule.Scope
    @Published var parameters: String
    @Published var shortcut: Int
    @Published var paused: Bool
    @Published var input = ""
    var offline: Bool { page == nil }
    var destination: String? {
        offline ? WebsiteFillRule.address(for: URL(string: address.trimmingCharacters(in: .whitespacesAndNewlines))) : key
    }
    typealias Step = WebsiteFillRule.Step
    struct Row: Identifiable {
        let id = UUID()
        var step: Step
    }

    @Published var rows: [Row] {
        didSet {
            if presentedResponse != nil { presentedResponse = nil }
            if !responses.isEmpty { responses.removeAll() }
            if feedback != nil { feedback = nil }
        }
    }
    @Published var onVisit: Bool
    @Published private(set) var savedRule: WebsiteFillRule?
    @Published private(set) var choices: [Step.Action: [WebController.WebsiteControlChoice]] = [:]
    @Published var feedback: String?
    @Published private(set) var execution: Task<WebController.WebsiteAutomationFailure?, Never>?
    @Published private(set) var runningIndex = 0
    @Published private(set) var responses: [UUID: WebController.WebsiteCurlResponse] = [:]
    @Published var presentedResponse: Row?

    convenience init(page: WebController, address: String, original: WebsiteFillRule?) {
        let key = page.store?.readIndex.profiles[page.profileID]?.websiteRuleKey(address) ?? address
        self.init(profileID: page.profileID, key: key, address: address, original: original, page: page)
    }

    init(profileID: UUID, key: String, address: String, original: WebsiteFillRule?,
         page: WebController? = nil, seed: WebsiteFillRule? = nil) {
        self.profileID = profileID
        self.page = page
        self.key = key
        self.address = address
        let suggestion = page == nil ? nil : URL(string: address).flatMap(WebsiteFillRule.suggestion(for:))
        let draft = original ?? seed ?? suggestion ?? WebsiteFillRule(field: "", text: "")
        name = draft.name ?? ""
        scope = draft.scope ?? .exact
        parameters = (draft.ignoredParameters ?? []).joined(separator: ", ")
        shortcut = draft.shortcut ?? 0
        paused = draft.paused == true
        rows = draft.steps.map { Row(step: $0) }
        onVisit = draft.onVisit
        savedRule = original
    }

    func current(in store: BrowserStore) -> Bool {
        guard let page else { return store.readIndex.profiles[profileID] != nil }
        return store.websiteAutomation === self && store.activeWebController() === page
            && page.websiteAutomationAddress == address
    }

    var preparedRule: WebsiteFillRule? {
        guard let destination else { return nil }
        var rule = WebsiteFillRule(steps: rows.map(\.step), onVisit: onVisit)
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
        rule.name = label.isEmpty ? nil : label
        rule.scope = scope == .exact ? nil : scope
        let keys = parameters.components(separatedBy: CharacterSet(charactersIn: ",， "))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        rule.ignoredParameters = keys.isEmpty ? nil : keys
        rule.shortcut = shortcut == 0 ? nil : shortcut
        rule.paused = paused ? true : nil
        return rule.prepared(at: destination)
    }

    var templates: [String] { WebsiteFillRule(steps: rows.map(\.step)).templates }
    var needsInput: Bool { templates.contains(where: WebsiteVariables.requiresInput) }
    var needsClipboard: Bool { templates.contains(where: WebsiteVariables.requiresClipboard) }

    var hasEnabledCurl: Bool {
        rows.contains { $0.step.isEnabled && $0.step.action == .curl }
    }

    func add(_ action: Step.Action) {
        let options = choices[action] ?? []
        let name = action == .fill && options.count == 1 ? options[0].id : ""
        if action == .curl {
            // A copied request may change the server. Revisit is opt-in for new network actions.
            if !hasEnabledCurl { onVisit = false }
            if savedRule == nil, rows.count == 1, rows[0].step.isEnabled,
                rows[0].step.action == .fill, rows[0].step.text.isEmpty,
                rows[0].step.target.isEmpty || (choices[.fill]?.count == 1 && rows[0].step.target == choices[.fill]?.first?.id)
            { rows.removeAll() }
        }
        rows.append(Row(step: Step(action, target: name)))
    }

    func readChoices(for action: Step.Action, in store: BrowserStore) async {
        guard let page else { return }
        let items = await page.websiteControlChoices(for: action, at: address)
        guard current(in: store), !Task.isCancelled else { return }
        choices[action] = items
        if action == .fill, items.count == 1 {
            for index in rows.indices
            where rows[index].step.isEnabled && rows[index].step.action == .fill && rows[index].step.target.isEmpty {
                rows[index].step.target = items[0].id
            }
        }
    }

    func inspect(in store: BrowserStore) async {
        guard let page, let rule = preparedRule, let url = URL(string: address) else { return }
        var warnings: [String] = []
        if let index = WebsiteVariables.invalidStep(in: rule, url: url, input: "input", clipboard: "clipboard") {
            warnings.append("第 \(index + 1) 步变量或引用无效")
        }
        for (index, step) in rule.steps.enumerated() where step.isEnabled {
            guard current(in: store), execution == nil, preparedRule == rule else { return }
            let result = await page.performWebsiteStep(step, at: address, automatic: true, inspect: true)
            if result != .done {
                let detail = result == .missing ? "当前未找到目标" : result == .disabled ? "目标暂不可用" : result.detail()
                warnings.append("第 \(index + 1) 步 · \(detail)")
            }
        }
        guard current(in: store), execution == nil, preparedRule == rule else { return }
        feedback = warnings.isEmpty ? "检查通过。未填写、点击或发送请求。" :
            warnings.prefix(3).joined(separator: "；") + "。检查只看当前页面。"
    }

    func save(run: Bool, in store: BrowserStore, source: String = "手动运行") {
        guard let page, execution == nil, let rule = preparedRule,
              !run || (rule.active && store.state.websiteAutomationPaused != true && (!needsInput || !input.isEmpty))
        else { return }
        // Store the workflow before a button can navigate away from its editor.
        guard persist(rule, in: store) else { return }
        guard run else {
            store.websiteAutomation = nil
            return
        }
        feedback = nil
        responses.removeAll()
        runningIndex = rule.steps.firstIndex(where: \.isEnabled) ?? 0
        for index in rows.indices where rows[index].step.action == .curl {
            rows[index].step = rule.steps[index]
        }
        let task = page.runWebsiteAutomation(
            rule, at: address, editorID: id, input: needsInput ? input : nil,
            clipboard: needsClipboard ? NSPasteboard.general.string(forType: .string) : nil, source: source,
            onResponse: { [self] index, response in responses[rows[index].id] = response },
            onStep: { [self] in runningIndex = $0 })
        execution = task
        Task { [self] in
            let failure = await task.value
            guard current(in: store) else { return }
            execution = nil
            if task.isCancelled {
                feedback = "运行已停止，规则已保存。"
                return
            }
            // Present once per manual run, including a non-2xx response that stopped the workflow.
            presentedResponse = rows.last { responses[$0.id] != nil }
            if failure == nil {
                if responses.isEmpty { store.websiteAutomation = nil }
                else {
                    let completed = rule.steps.filter(\.isEnabled).count
                    feedback = "已完成 \(completed) 步。响应预览仅在本次运行中显示。"
                }
            } else if let failure {
                let step = rule.steps[failure.index]
                let reason = failure.reason.detail(status: responses[rows[failure.index].id]?.status)
                feedback = "规则已保存。第 \(failure.index + 1) 步「\(step.action.title)」已停止。\(reason)"
            }
        }
    }

    func persist(_ rule: WebsiteFillRule?, in store: BrowserStore) -> Bool {
        guard current(in: store), let destination = rule == nil ? key : destination else { return false }
        let saved = store.saveWebsiteRule(profile: profileID, key: key, expected: savedRule, rule: rule, destination: destination)
        if saved {
            savedRule = rule
            page?.resetWebsiteAutomation(keeping: address)
        } else {
            feedback = "规则已变化，或网址、快捷键已占用。请检查后重试。"
        }
        return saved
    }
}

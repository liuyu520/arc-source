import AppKit
import ArcReplicaCore
import WebKit

/// Session-only. No field values, selectors, request text or response bodies.
struct WebsiteRun: Identifiable {
    struct Step {
        let index: Int
        let action: WebsiteFillRule.Step.Action
        let elapsed: TimeInterval
        let result: WebController.WebsiteStepResult
        let status: Int?
    }
    let id = UUID()
    let date = Date()
    let profileID: UUID
    let key: String
    let source: String
    var steps: [Step] = []
    var failure: WebController.WebsiteAutomationFailure?
    var elapsed: TimeInterval = 0

    static func skipped(_ profileID: UUID, _ key: String, _ reason: WebController.WebsiteStepResult) -> Self {
        Self(profileID: profileID, key: key, source: "自动重访", failure: .init(index: -1, reason: reason))
    }

    var summary: String {
        guard let failure else { return "已完成 \(steps.count) 步" }
        let prefix = failure.index < 0 ? "" : "第 \(failure.index + 1) 步 · "
        return prefix + failure.reason.detail(status: steps.last?.status)
    }
}

extension WebController.WebsiteStepResult {
    func detail(status: Int? = nil) -> String {
        switch self {
        case .done: return "成功"
        case .missing: return "等待超时，未找到可见的目标。"
        case .disabled: return "等待超时，目标仍处于禁用状态。"
        case .ambiguous: return "找到多个目标，请从页面选择具体控件或填写唯一的选择器。"
        case .invalid: return "CSS 选择器无效。"
        case .occupied: return "输入框已有其他内容，已保留。"
        case .incomplete: return "请补全目标和填写内容。"
        case .httpFailure: return "服务器返回 HTTP \(status ?? 0)。"
        case .requestFailed: return "请求失败，请检查网络、站点策略和重定向地址。"
        case .timedOut: return "请求超过 30 秒，请先确认服务器是否已处理。"
        case .redirected: return "服务器返回重定向。添加 -L 可跟随同源重定向。"
        case .unavailable: return "页面、文档或规则已更改，或页面尚未就绪。"
        case .reset: return "页面重绘后未保留填写值，已停止后续步骤。"
        case .variable: return "变量无有效值，请检查输入、网址参数或前一步的完整 JSON。"
        case .paused: return "自动化或步骤已暂停。"
        case .cancelled: return "运行已取消。"
        case .conflicted: return "多条规则匹配此页，已跳过。请收窄匹配范围。"
        }
    }
}

struct WebsiteLaunch {
    let id = UUID()
    let tab: UUID
}

extension BrowserStore {
    func recordWebsiteRun(_ value: WebsiteRun) {
        var run = value
        run.elapsed = Date().timeIntervalSince(run.date)
        if run.failure?.index == -1, let last = websiteRuns.first,
           last.key == run.key, last.profileID == run.profileID, last.failure?.reason == run.failure?.reason,
           run.date.timeIntervalSince(last.date) < 2 { return }
        websiteRuns = [run] + websiteRuns.prefix(99)
    }

    func websiteHistory(_ profile: UUID, _ key: String) -> [WebsiteRun] {
        websiteRuns.filter { $0.profileID == profile && $0.key == key }
    }

    func saveWebsiteRule(profile: UUID, key: String, expected: WebsiteFillRule?, rule: WebsiteFillRule?,
                         destination: String? = nil) -> Bool {
        guard let index = state.profiles.firstIndex(where: { $0.id == profile }) else { return false }
        if let slot = rule?.shortcut, BrowserCommands.definitions.contains(where: {
            $0.effectiveShortcut(in: state).display == Self.websiteShortcut(slot).display
        }) { return false }
        var changed = state.profiles[index]
        guard changed.replaceWebsiteRule(at: key, expected: expected, with: rule, movingTo: destination) else { return false }
        guard changed != state.profiles[index] else { return true }
        return change { $0.profiles[index] = changed }
    }

    static func websiteShortcut(_ slot: Int) -> BrowserShortcut {
        BrowserShortcut(key: String(slot), modifiers: [.command, .control, .option])
    }

    func performWebsiteShortcut(_ event: NSEvent) -> Bool {
        guard palette == nil, library == nil, websiteAutomation == nil, websiteRecording == nil,
              state.websiteAutomationPaused != true, let rules = readIndex.profiles[state.currentSpace.profileID]?.websiteFillRules,
              event.modifierFlags.isSuperset(of: [.command, .control, .option]) else { return false }
        let matches = rules.filter { _, rule in
            rule.active && rule.shortcut.map { Self.websiteShortcut($0).matches(event) } == true
        }
        guard matches.count == 1, let match = matches.first,
              !BrowserCommands.definitions.contains(where: { $0.effectiveShortcut(in: state).matches(event) })
        else { return false }
        if !event.isARepeat { launchWebsiteRule(match.key, profile: state.currentSpace.profileID) }
        return true
    }

    func launchWebsiteRule(_ key: String, profile: UUID) {
        guard websiteLaunch == nil, websiteAutomation == nil, websiteRecording == nil,
              state.websiteAutomationPaused != true, state.currentSpace.profileID == profile,
              let rule = readIndex.profiles[profile]?.websiteFillRules?[key], rule.active,
              let id = open(key, route: false, profileID: profile, websiteSpace: state.currentSpaceID),
              let page = controllers[id] as? WebController, page.profileID == profile else { return }
        let request = WebsiteLaunch(tab: id)
        websiteLaunch = request
        websiteLaunchTask = Task { [weak self, weak page] in
            defer { if self?.websiteLaunch?.id == request.id { self?.websiteLaunch = nil; self?.websiteLaunchTask = nil } }
            let end = ContinuousClock.now + .seconds(20)
            while !Task.isCancelled, let self, let page, websiteLaunch?.id == request.id,
                  activeWebController() === page, websiteAutomation == nil, websiteRecording == nil,
                  state.websiteAutomationPaused != true, readIndex.profiles[profile]?.websiteFillRules?[key] == rule {
                if !page.web.isLoading && page.websiteAutomationAddress == key && page.credentialDocument != nil {
                    guard page.runningWebsiteID == nil else { message = "此页已有自动化正在执行。"; return }
                    let editor = WebsiteAutomationTarget(page: page, address: key, original: rule)
                    websiteAutomation = editor
                    if !rule.requiresManualRun { editor.save(run: true, in: self, source: "快捷指令") }
                    return
                }
                if ContinuousClock.now >= end {
                    message = "目标页面尚未就绪或网址已变化，已取消快捷指令。"
                    return
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    func pauseWebsiteAutomation(_ paused: Bool) {
        guard change({ $0.websiteAutomationPaused = paused ? true : nil }), paused else { return }
        websiteLaunchTask?.cancel()
        for case let page as WebController in controllers.values where page.runningWebsiteID != nil {
            page.resetWebsiteAutomation(keeping: page.websiteAutomationAddress)
        }
    }
}

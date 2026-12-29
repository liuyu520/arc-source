import ArcReplicaCore
import SwiftUI
import UniformTypeIdentifiers

struct WebsiteRuleFile: Codable {
    let address: String
    let rule: WebsiteFillRule

    @MainActor func reviewedDraft(profile: UUID) -> WebsiteAutomationTarget? {
        guard let address = WebsiteFillRule.address(for: URL(string: address)),
              var safe = rule.prepared(at: address) else { return nil }
        safe.onVisit = false
        safe.shortcut = nil
        safe.paused = true
        return WebsiteAutomationTarget(profileID: profile, key: address, address: address, original: nil, seed: safe)
    }
}

struct WebsiteAutomationSettings: View {
    @ObservedObject var store: BrowserStore
    @State private var query = ""
    @State private var draft: WebsiteAutomationTarget?
    @State private var historyKey: String?
    @State private var feedback: String?
    @State private var restore: WebsiteRuleVersion?
    @State private var exportKey: String?
    @State private var showVersions = false

    private var profile: BrowserProfile { store.readIndex.profiles[store.state.currentSpace.profileID] ?? store.state.defaultProfile }
    private var rules: [String: WebsiteFillRule] { profile.websiteFillRules ?? [:] }
    private var keys: [String] {
        rules.keys.filter { key in
            query.isEmpty || key.localizedCaseInsensitiveContains(query)
                || rules[key]?.title(at: key).localizedCaseInsensitiveContains(query) == true
        }.sorted()
    }

    var body: some View {
        Section {
            Toggle("暂停所有 Profile 的网站自动化", isOn: Binding(
                get: { store.state.websiteAutomationPaused == true }, set: store.pauseWebsiteAutomation))
            HStack {
                TextField("按名称或网址搜索", text: $query).textFieldStyle(.roundedBorder)
                Button("新建") {
                    draft = WebsiteAutomationTarget(profileID: profile.id, key: "", address: "", original: nil)
                }
                Button("导入…", action: importRule)
            }
            Text("⌘T 后输入 > 和名称即可运行。导入和复制的规则默认暂停，需要先检查步骤。")
                .font(.caption).foregroundStyle(.secondary)
            if let feedback { Text(feedback).foregroundStyle(.secondary) }
            if keys.isEmpty { Text(rules.isEmpty ? "当前 Profile 暂无规则" : "没有匹配的规则").foregroundStyle(.secondary) }
            ForEach(keys, id: \.self) { key in
                if let rule = rules[key] { row(key, rule) }
            }
            DisclosureGroup("版本历史 · \((profile.websiteRuleVersions ?? []).count)", isExpanded: $showVersions) {
                Text("本机保留最近 40 次修改和删除前的规则。恢复会保留当前版本。").font(.caption).foregroundStyle(.secondary)
                ForEach(profile.websiteRuleVersions ?? []) { version in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(version.rule.title(at: version.address)).lineLimit(1)
                            Text(version.address).font(.caption).lineLimit(1).truncationMode(.middle).help(version.address)
                        }
                        Spacer()
                        Text(version.date.formatted(date: .numeric, time: .standard)).font(.caption)
                        Button("恢复…") { restore = version }
                    }
                }
            }
        }
        .sheet(item: $draft) { editor in WebsiteAutomationEditor(store: store, target: editor) }
        .confirmationDialog("恢复此版本？", isPresented: present($restore), titleVisibility: .visible, presenting: restore) { version in
            Button("恢复") { update(version.address, version.rule) }
        } message: { version in
            Text("\(version.rule.title(at: version.address)) · \(version.rule.steps.count) 步。\(version.rule.onVisit && version.rule.active ? "恢复后将自动重访执行。" : "不会自动执行。")")
        }
        .confirmationDialog("导出完整规则？", isPresented: present($exportKey), titleVisibility: .visible, presenting: exportKey) { key in
            Button("选择保存位置…") { exportRule(key) }
        } message: { _ in Text("JSON 包含完整网址、填写内容和已保存的请求。请勿分享敏感数据。") }
    }

    private func present<T>(_ value: Binding<T?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }

    private func row(_ key: String, _ rule: WebsiteFillRule) -> some View {
        let history = store.websiteHistory(profile.id, key)
        return HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(rule.title(at: key)).lineLimit(1).fontWeight(.medium)
                    Text(!rule.active ? "已暂停" : rule.onVisit ? "自动重访" : "手动运行").font(.caption)
                    if let slot = rule.shortcut { Text(BrowserStore.websiteShortcut(slot).display).font(.caption) }
                }
                Text(key).lineLimit(1).truncationMode(.middle).font(.caption).foregroundStyle(.secondary).help(key)
                if rule.prepared(at: key) == nil {
                    Text("配置无效，请检查网址或步骤").foregroundStyle(.orange).font(.caption)
                } else if let latest = history.first {
                    Text(latest.summary).font(.caption).lineLimit(1)
                        .foregroundStyle(latest.failure == nil ? Color.secondary : .orange)
                }
            }
            Spacer()
            Button("记录") { historyKey = key }
                .popover(isPresented: Binding(get: { historyKey == key }, set: { if !$0 { historyKey = nil } })) {
                    WebsiteHistoryView(history: history)
                }
            Button("编辑") { draft = WebsiteAutomationTarget(profileID: profile.id, key: key, address: key, original: rule) }
            Menu {
                Button(rule.paused == true ? "恢复规则" : "暂停规则") {
                    var edited = rule
                    edited.paused = rule.paused == true ? nil : true
                    update(key, edited)
                }
                Button("复制到其他网址…") {
                    var copy = rule
                    copy.onVisit = false
                    copy.paused = true
                    copy.shortcut = nil
                    draft = WebsiteAutomationTarget(profileID: profile.id, key: "", address: key, original: nil, seed: copy)
                }
                Button("导出 JSON…") { exportKey = key }
                Button("删除规则", role: .destructive) { update(key, nil) }
            } label: { Image(systemName: "ellipsis.circle") }.fixedSize().accessibilityLabel("规则操作")
        }
    }

    private func update(_ key: String, _ rule: WebsiteFillRule?) {
        let saved = store.saveWebsiteRule(profile: profile.id, key: key, expected: rules[key], rule: rule)
        feedback = saved ? (rule == nil ? "已删除，可从版本历史恢复。" : "已保存规则。") : "保存失败，请检查快捷键冲突或规则内容。"
    }

    private func importRule() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 1_048_576,
              let data = try? Data(contentsOf: url), let file = try? JSONDecoder().decode(WebsiteRuleFile.self, from: data),
              let editor = file.reviewedDraft(profile: profile.id) else {
            feedback = "导入失败，请检查 JSON、网址、同源请求和文件大小（最多 1 MB）。"
            return
        }
        draft = editor
    }

    private func exportRule(_ key: String) {
        guard let rule = rules[key]?.prepared(at: key) else { feedback = "规则无效，无法导出。"; return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "网站自动化.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(WebsiteRuleFile(address: key, rule: rule))
            try data.write(to: url, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            feedback = "已导出规则。"
        } catch { feedback = error.localizedDescription }
    }
}

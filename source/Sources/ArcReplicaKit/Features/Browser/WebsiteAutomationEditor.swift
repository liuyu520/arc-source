import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

extension WebsiteFillRule.Step.Action {
    var title: String {
        switch self {
        case .fill: "填写输入框"
        case .click: "点击按钮"
        case .waitForElement: "等待元素出现"
        case .curl: "执行 cURL"
        }
    }

    fileprivate var icon: String {
        switch self {
        case .fill: "pencil.line"
        case .click: "cursorarrow.click"
        case .waitForElement: "hourglass"
        case .curl: "network"
        }
    }

    fileprivate var targetLabel: String {
        switch self {
        case .fill: "目标输入框"
        case .click: "目标按钮"
        case .waitForElement: "元素选择器"
        case .curl: "cURL 命令"
        }
    }

    fileprivate var placeholder: String {
        switch self {
        case .fill: "标签、占位文字或 css: 选择器"
        case .click: "按钮或链接名称，或 css: 选择器"
        case .waitForElement: "CSS 选择器，例如 #results"
        case .curl: "curl '/api/items'"
        }
    }
}

struct WebsiteAutomationEditor: View {
    private typealias Step = WebsiteFillRule.Step
    @ObservedObject var store: BrowserStore
    @ObservedObject var target: WebsiteAutomationTarget
    @State private var listHeight: CGFloat = 120
    @State private var details = false
    @State private var history = false
    @State private var recording = false
    @Environment(\.dismiss) private var dismiss

    private var runs: [WebsiteRun] { store.websiteHistory(target.profileID, target.key) }
    private var runnable: Bool {
        target.preparedRule?.active == true && store.state.websiteAutomationPaused != true
            && (!target.needsInput || !target.input.isEmpty)
    }

    private func close() {
        if target.offline { dismiss() } else { store.websiteAutomation = nil }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(target.name.isEmpty ? "网站自动化" : target.name).font(.title2.bold()).lineLimit(1)
                if target.savedRule == nil { Text("尚未保存").foregroundStyle(.secondary) }
                Spacer()
                if !target.offline {
                    Button("检查") { Task { await target.inspect(in: store) } }
                        .disabled(target.execution != nil || target.preparedRule?.active != true)
                        .help("只检查当前控件、变量引用和请求格式，不执行操作")
                    Button("录制…", systemImage: "record.circle") { recording = true }
                        .disabled(target.execution != nil || target.page?.runningWebsiteID != nil)
                        .confirmationDialog("录制当前页面的填写和点击？", isPresented: $recording, titleVisibility: .visible) {
                            Button("开始录制") { Task { await store.beginWebsiteRecording(target) } }
                        } message: {
                            Text("最多 5 分钟。跳过识别出的敏感字段，仍请避免输入隐私数据。切换标签或导航会取消录制。")
                        }
                }
                Button("记录", systemImage: "clock") { history = true }
                    .popover(isPresented: $history) { WebsiteHistoryView(history: runs) }
                Button("规则设置", systemImage: "slider.horizontal.3") { details = true }
                    .disabled(target.execution != nil)
                    .popover(isPresented: $details) { WebsiteAutomationDetails(target: target) }
            }
            if target.offline {
                TextField("完整网址 https://…", text: $target.address).textFieldStyle(.roundedBorder)
            } else {
                Text(target.address).font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle).help(target.address)
                if target.key != target.address {
                    Text("匹配规则 · " + target.key).font(.caption).lineLimit(1).truncationMode(.middle)
                } else if target.savedRule == nil, let profile = store.readIndex.profiles[target.profileID],
                          let url = URL(string: target.address), let rules = profile.websiteFillRules,
                          rules.keys.contains(where: { URL(string: $0)?.host == url.host }) {
                    Text(profile.websiteMatches(target.address).count > 1 ? "多条规则匹配此页，已跳过自动运行。" :
                        "此网站有其他规则，当前网址未匹配。可在设置中核对参数和路由。")
                        .font(.caption).foregroundStyle(.orange)
                }
            }
            if let run = runs.first {
                Text("上次 · \(run.source) · \(run.summary) · \(Int(run.elapsed * 1000)) ms")
                    .font(.caption).lineLimit(1).foregroundStyle(run.failure == nil ? Color.secondary : .orange)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach($target.rows) { $row in
                            if let index = target.rows.firstIndex(where: { $0.id == row.id }) {
                                stepEditor($row.step, index: index).id(row.id)
                            }
                        }
                    }
                    .padding(3)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        listHeight = $0
                    }
                }
                .frame(height: min(listHeight, 335))
                .scrollBounceBehavior(.basedOnSize)
                .onChange(of: target.rows.count) { old, new in
                    if new > old, let id = target.rows.last?.id { proxy.scrollTo(id, anchor: .bottom) }
                }
            }
            .disabled(target.execution != nil)
            HStack(spacing: 8) {
                Text("添加步骤").foregroundStyle(.secondary)
                addButton(.fill)
                addButton(.click)
                addButton(.waitForElement)
                addButton(.curl)
            }
            .disabled(target.execution != nil)
            HStack {
                Toggle("再次打开此页时自动运行", isOn: Binding(
                    get: { target.onVisit && !target.needsInput && !target.needsClipboard },
                    set: { target.onVisit = $0 }))
                    .disabled(target.execution != nil || target.needsInput || target.needsClipboard)
                if store.state.websiteAutomationPaused == true || target.paused {
                    Text("自动化已暂停").foregroundStyle(.orange)
                } else if target.needsInput || target.needsClipboard {
                    Text(target.needsClipboard ? "仅手动运行，会读取剪贴板" : "运行时需要输入").font(.caption)
                } else if !target.rows.isEmpty, !target.rows.contains(where: { $0.step.isEnabled }) {
                    Text("全部步骤已暂停").font(.caption).foregroundStyle(.secondary)
                } else if target.onVisit, target.hasEnabledCurl {
                    Text("重访时将重新发送请求").font(.caption).foregroundStyle(.secondary)
                } else if target.onVisit, target.savedRule == nil {
                    Text("保存后生效").font(.caption).foregroundStyle(.secondary)
                }
            }
            if !target.offline && target.needsInput {
                TextField("本次运行的 {{input}}，不会保存", text: $target.input)
                    .textFieldStyle(.roundedBorder).disabled(target.execution != nil)
            }
            if target.execution != nil {
                HStack {
                    ProgressView().controlSize(.small)
                    Text("正在执行第 \(target.runningIndex + 1) 步，共 \(target.rows.count) 步").font(.callout)
                }
            } else if target.preparedRule == nil && (target.scope == .parameters || target.scope == .route) {
                Text("请检查步骤和匹配条件。不能忽略租户、账号、认证参数。").font(.caption).foregroundStyle(.orange)
            } else if let feedback = target.feedback {
                Text(feedback).foregroundStyle(.secondary).font(.callout)
            }
            Divider()
            HStack {
                if target.savedRule != nil {
                    Button("删除规则", role: .destructive) {
                        if target.persist(nil, in: store) { close() }
                    }.disabled(target.execution != nil)
                }
                Spacer()
                if let execution = target.execution {
                    Button("停止") { execution.cancel() }.keyboardShortcut(.cancelAction)
                } else {
                    let rule = target.preparedRule
                    Button(target.responses.isEmpty ? "取消" : "关闭") { close() }
                        .keyboardShortcut(.cancelAction)
                    if target.offline {
                        Button("保存") {
                            if let rule, target.persist(rule, in: store) { close() }
                        }.disabled(rule == nil).keyboardShortcut(.defaultAction)
                    } else {
                        Button("仅保存") { target.save(run: false, in: store) }.disabled(rule == nil)
                        Button("保存并运行") { target.save(run: true, in: store) }
                            .keyboardShortcut(target.responses.isEmpty && runnable ? .defaultAction : nil)
                            .disabled(!runnable)
                    }
                }
            }
        }
        .padding(20).frame(width: 612)
        .dialogMovable()
        .sheet(item: $target.presentedResponse) { row in
            WebsiteCurlResults(target: target, selectedID: row.id).dialogMovable()
        }
        .task(id: Set(target.rows.map(\.step.action))) {
            for action in [Step.Action.fill, .click] where target.rows.contains(where: { $0.step.action == action })
            {
                await target.readChoices(for: action, in: store)
            }
        }
        .onDisappear { target.execution?.cancel() }
        .onChange(of: target.current(in: store)) { _, valid in
            if !valid, store.websiteAutomation?.id == target.id { store.websiteAutomation = nil }
        }
    }

    private func addButton(_ action: Step.Action) -> some View {
        Button {
            target.add(action)
        } label: {
            Label(action.title, systemImage: action.icon)
        }
        .accessibilityLabel("添加\(action.title)步骤")
    }

    private func stepEditor(_ step: Binding<Step>, index: Int) -> some View {
        let action = step.wrappedValue.action
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("第 \(index + 1) 步").foregroundStyle(.secondary)
                Label(action.title, systemImage: action.icon).fontWeight(.semibold)
                Spacer()
                Toggle(step.wrappedValue.isEnabled ? "已启用" : "已暂停", isOn: step.isEnabled)
                    .toggleStyle(.switch).controlSize(.small).foregroundStyle(.secondary)
                    .accessibilityLabel("启用第 \(index + 1) 步")
                    .accessibilityIdentifier("website-enabled-\(index + 1)")
                    .help("暂停后，手动运行和自动重访都会跳过这一步，保留已填内容。")
                stepButton("上移", symbol: "chevron.up", index: index) { target.rows.swapAt(index, index - 1) }
                    .disabled(index == 0)
                stepButton("下移", symbol: "chevron.down", index: index) { target.rows.swapAt(index, index + 1) }
                    .disabled(index + 1 == target.rows.count)
                stepButton("移除", symbol: "minus.circle", index: index) { target.rows.remove(at: index) }
            }
            if action == .curl {
                let row = target.rows[index]
                WebsiteCurlEditor(
                    command: step.target, address: target.address, index: index, response: target.responses[row.id]
                ) { target.presentedResponse = row }
            } else {
                targetEditor(step, index: index)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: Radius.sm))
    }

    private func targetEditor(_ step: Binding<Step>, index: Int) -> some View {
        let action = step.wrappedValue.action
        return Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
            GridRow {
                Text(action.targetLabel)
                HStack {
                    TextField(action.placeholder, text: step.target)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel(action.targetLabel)
                        .accessibilityIdentifier("website-target-\(index + 1)")
                    if action != .waitForElement && !target.offline {
                        Menu("从页面选择") {
                            ForEach(target.choices[action] ?? []) { choice in
                                Button(choice.title) { step.wrappedValue.target = choice.id }
                            }
                            if target.choices[action]?.isEmpty == false { Divider() }
                            Button("重新读取") { Task { await target.readChoices(for: action, in: store) } }
                        }.fixedSize()
                            .disabled(target.choices[action] == nil)
                            .accessibilityIdentifier("website-picker-\(index + 1)")
                    }
                }
            }
            if action == .fill {
                GridRow {
                    Text("固定文本")
                    HStack {
                        TextField("要填入的内容", text: step.text)
                        .textFieldStyle(.roundedBorder)
                            .accessibilityLabel("固定文本")
                        WebsiteVariableMenu(step: step)
                    }
                }
            }
        }
    }

    private func stepButton(_ name: String, symbol: String, index: Int, action: @escaping () -> Void)
        -> some View
    {
        Button(action: action) { Image(systemName: symbol).frame(width: 18, height: 18) }
            .buttonStyle(.borderless).accessibilityLabel("\(name)第 \(index + 1) 步").help(name)
    }
}

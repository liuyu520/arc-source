import ArcReplicaCore
import SwiftUI

extension WebsiteFillRule.Scope {
    var title: String {
        switch self {
        case .exact: "完整网址"
        case .parameters: "忽略指定参数"
        case .path: "路径与查询串"
        case .route: "单页应用路由"
        case .prefix: "路径前缀"
        }
    }

    var explanation: String {
        switch self {
        case .exact: "协议、域名、端口、路径、参数及片段都要一致。"
        case .parameters: "仅忽略下列查询参数。租户、账户和认证参数必须保留。"
        case .path: "可忽略普通锚点，保留查询串和 #/ 开头的页面路由。"
        case .route: "同时处理网址和 # 路由中的指定参数，保留页面路径和路由。"
        case .prefix: "允许该路径及其子路径，查询串和片段必须一致。"
        }
    }
}

struct WebsiteAutomationDetails: View {
    @ObservedObject var target: WebsiteAutomationTarget

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("规则设置").font(.headline)
            TextField("名称（用于命令栏搜索）", text: $target.name).textFieldStyle(.roundedBorder)
            Picker("网址匹配", selection: $target.scope) {
                ForEach(WebsiteFillRule.Scope.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            if target.scope == .parameters || target.scope == .route {
                TextField("要忽略的参数名，用逗号分隔", text: $target.parameters).textFieldStyle(.roundedBorder)
            }
            Text(target.scope.explanation).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Picker("快捷键", selection: $target.shortcut) {
                Text("无").tag(0)
                ForEach(1...9, id: \.self) { slot in Text(BrowserStore.websiteShortcut(slot).display).tag(slot) }
            }
            Toggle("暂停这条规则", isOn: $target.paused)
            Text("在 ⌘T 命令栏输入 > 和规则名称即可运行。快捷键仅在当前 Profile 生效。")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }.frame(width: 306).padding(16)
    }
}

struct WebsiteHistoryView: View {
    let history: [WebsiteRun]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("运行记录").font(.headline)
            Text("仅保留本次浏览器会话中的记录，不保存输入值与响应正文。")
                .font(.caption).foregroundStyle(.secondary)
            if history.isEmpty { Text("本次会话尚无运行记录").foregroundStyle(.secondary) }
            else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(history) { run in
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Image(systemName: run.failure == nil ? "checkmark.circle.fill" : "exclamationmark.circle")
                                        .foregroundStyle(run.failure == nil ? Color.green : .orange)
                                    Text(run.source).fontWeight(.medium)
                                    Spacer()
                                    Text(run.date.formatted(date: .abbreviated, time: .standard))
                                    Text("\(Int(run.elapsed * 1000)) ms").monospacedDigit()
                                }
                                Text(run.summary).fixedSize(horizontal: false, vertical: true)
                                ForEach(run.steps, id: \.index) { step in
                                    HStack {
                                        Text("\(step.index + 1) · \(step.action.title)")
                                        Text(step.result.detail(status: step.status)).lineLimit(1)
                                        Spacer()
                                        if let status = step.status { Text("HTTP \(status)") }
                                        Text("\(Int(step.elapsed * 1000)) ms").monospacedDigit()
                                    }.font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Divider()
                        }
                    }
                }.frame(height: min(325, CGFloat(history.count * 130 + 60)))
            }
        }.frame(width: 420, alignment: .leading).padding(16)
    }
}

struct WebsiteVariableMenu: View {
    @Binding var step: WebsiteFillRule.Step
    var body: some View {
        Menu(step.useVariables == true ? "变量已启用" : "插入变量") {
            ForEach(["date", "yesterday", "timestamp", "input", "clipboard", "url.param.name", "step1.response.data.id"], id: \.self) { key in
                Button("{{\(key)}}") {
                    step.useVariables = true
                    step.text += "{{\(key)}}"
                }
            }
            Divider()
            Button(step.useVariables == true ? "按原文填写" : "解析已有变量") {
                step.useVariables = step.useVariables == true ? nil : true
            }
        }.fixedSize().help("参数名和步骤编号可修改。input 与 clipboard 只在手动运行时读取。")
    }
}

import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct WebsiteCurlEditor: View {
    @Binding var command: String
    let address: String
    let index: Int
    let response: WebController.WebsiteCurlResponse?
    let showResponse: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label("使用当前网站的 Cookie", systemImage: "lock.shield")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("粘贴 cURL") {
                    if let text = NSPasteboard.general.string(forType: .string) { command = text }
                }
                .controlSize(.small)
            }
            TextEditor(text: $command)
                .font(.system(.callout, design: .monospaced))
                .autocorrectionDisabled().scrollContentBackground(.hidden)
                .padding(6).frame(height: 96)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: Radius.sm))
                .accessibilityLabel("cURL 命令")
                .accessibilityIdentifier("website-curl-\(index + 1)")
            summary.font(.callout)
            if let response {
                HStack {
                    WebsiteCurlStatus(response: response)
                    Spacer()
                    Button("查看响应", action: showResponse).controlSize(.small)
                    if !response.preview.isEmpty {
                        CopyCurlPreview(text: response.preview)
                    }
                }
            }
        }
    }

    @ViewBuilder private var summary: some View {
        if command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text("粘贴浏览器复制的 cURL (bash)，或输入 curl '/api/items'。仅支持同源请求。")
                .foregroundStyle(.secondary)
        } else {
            switch Result(catching: { try WebsiteCurlRequest(command, relativeTo: address) }) {
            case .success(let request):
                HStack {
                    Text(request.method).fontWeight(.semibold).foregroundStyle(Color.accentColor)
                    Text(verbatim: request.url.absoluteString).lineLimit(1).truncationMode(.middle)
                }
                Text(request.removedCookies
                    ? "保存时会移除粘贴的 Cookie。其他请求头和正文会随规则保存。"
                    : "其他请求头和正文会随规则保存。请勿在其中包含密钥。")
                    .font(.caption).foregroundStyle(.secondary)
            case .failure(let error):
                Label(error.localizedDescription, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
            }
        }
    }
}

extension WebController.WebsiteCurlResponse {
    var formattedJSON: String? {
        // Some servers send JSON as text/plain. Never re-encode a partial response.
        guard !truncated, !preview.isEmpty,
            let object = try? JSONSerialization.jsonObject(with: Data(preview.utf8)),
            let data = try? JSONSerialization.data(
                withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        else { return nil }
        return String(decoding: data, as: UTF8.self)
    }
}

private struct WebsiteCurlStatus: View {
    let response: WebController.WebsiteCurlResponse

    var body: some View {
        let ok = (200..<300).contains(response.status)
        Label("HTTP \(response.status)", systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
            .foregroundStyle(ok ? Color.green : Color.red).fontWeight(.medium)
        if response.truncated { Text("仅显示前 8 KB").foregroundStyle(.secondary) }
    }
}

private struct CopyCurlPreview: View {
    let text: String

    var body: some View {
        Button("复制预览") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        }.controlSize(.small)
    }
}

struct WebsiteCurlResults: View {
    @ObservedObject var target: WebsiteAutomationTarget
    @State var selectedID: UUID
    @State private var showRaw = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("cURL 执行结果").font(.title2.bold())
                Spacer()
                if target.responses.count > 1 {
                    Picker("请求", selection: $selectedID) {
                        ForEach(Array(target.rows.enumerated()), id: \.element.id) { index, row in
                            if let response = target.responses[row.id] {
                                Text("第 \(index + 1) 步 · HTTP \(response.status)").tag(row.id)
                            }
                        }
                    }.fixedSize()
                } else if target.rows.count > 1, let index = target.rows.firstIndex(where: { $0.id == selectedID }) {
                    Text("第 \(index + 1) 步").foregroundStyle(.secondary)
                }
            }
            if let response = target.responses[selectedID] {
                let json = response.formattedJSON
                let text = showRaw ? response.preview : (json ?? response.preview)
                HStack {
                    WebsiteCurlStatus(response: response)
                    Spacer()
                    if json != nil {
                        Picker("显示格式", selection: $showRaw) {
                            Text("格式化 JSON").tag(false)
                            Text("原文").tag(true)
                        }.pickerStyle(.segmented).labelsHidden().fixedSize()
                    }
                }
                ScrollView {
                    if text.isEmpty {
                        Text("响应为空或没有可预览的文本").foregroundStyle(.secondary)
                    } else {
                        Text(verbatim: text)
                            .font(.system(.callout, design: .monospaced))
                            .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(10).frame(maxWidth: .infinity, minHeight: 320, maxHeight: 320)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: Radius.sm))
                .id(selectedID)
                HStack {
                    if !text.isEmpty { CopyCurlPreview(text: text) }
                    Spacer()
                    Button("关闭") { dismiss() }.keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(20).frame(width: 580)
        .onExitCommand { dismiss() }
    }
}

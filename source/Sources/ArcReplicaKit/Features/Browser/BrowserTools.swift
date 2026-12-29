import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

/// One draft per presentation. Changing tools never replaces the original input.
@MainActor final class BrowserTools: ObservableObject, Identifiable {
    enum Mode: String, CaseIterable {
        case qr = "生成二维码"
        case encode = "URL 编码"
        case decode = "URL 解码"
        case unescape = "HTML 反转义"
        case escape = "HTML 转义"
    }

    enum Output {
        case empty, image(NSImage), text(String), error(String)

        var pasteboardItem: NSPasteboardWriting? {
            switch self {
            case .image(let image): return image
            case .text(let text): return text as NSString
            case .empty, .error: return nil
            }
        }
    }

    @Published var mode: Mode = .qr { didSet { convert() } }
    @Published var input = "" { didSet { convert() } }
    @Published private(set) var copied = false
    private(set) var output: Output = .empty

    private func convert() {
        copied = false
        guard !input.isEmpty else { output = .empty; return }
        switch mode {
        case .qr:
            guard input.utf8.count <= PageQRCode.maximumBytes else {
                output = .error("内容过长，请缩短至 \(PageQRCode.maximumBytes) 个 UTF-8 字节以内。")
                return
            }
            output = PageQRCode.image(for: input).map(Output.image) ?? .error("无法生成二维码")
        case .encode:
            output = TextConversions.encodeURLComponent(input).map(Output.text) ?? .error("无法编码此文本")
        case .decode:
            output = input.removingPercentEncoding.map(Output.text)
                ?? .error("无法解码，请检查 % 后的两位十六进制数字和 UTF-8 编码。")
        case .unescape: output = .text(TextConversions.unescapeHTML(input))
        case .escape: output = .text(TextConversions.escapeHTML(input))
        }
    }

    func copy(to pasteboard: NSPasteboard = .general) {
        guard let item = output.pasteboardItem else { return }
        pasteboard.clearContents()
        copied = pasteboard.writeObjects([item])
    }
}

struct BrowserToolsView: View {
    @ObservedObject var tools: BrowserTools
    @Environment(\.dismiss) private var dismiss
    @FocusState private var editing: Bool

    private var fieldBackground: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.sm)
        return shape.fill(Color(nsColor: .textBackgroundColor))
            .overlay(shape.strokeBorder(Line.separator, lineWidth: 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("工具").font(.title2.bold())
                Spacer()
                Label("仅在本机处理", systemImage: "lock").font(.caption).foregroundStyle(.secondary)
            }
            Picker("工具", selection: $tools.mode) {
                ForEach(BrowserTools.Mode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .labelsHidden().pickerStyle(.segmented).frame(maxWidth: .infinity)
            .accessibilityIdentifier(InterfaceID.toolsMode)

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("输入").fontWeight(.medium)
                    if tools.mode == .qr {
                        Text("\(tools.input.utf8.count) / \(PageQRCode.maximumBytes) 字节")
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("粘贴") {
                        if let text = NSPasteboard.general.string(forType: .string) { tools.input = text }
                        editing = true
                    }.accessibilityIdentifier("tools.paste")
                    Button("清空") {
                        tools.input = ""
                        editing = true
                    }.disabled(tools.input.isEmpty).accessibilityIdentifier("tools.clear")
                }.controlSize(.small)
                TextEditor(text: $tools.input)
                    .font(.system(.callout, design: .monospaced))
                    .autocorrectionDisabled().scrollContentBackground(.hidden)
                    .focused($editing).padding(6).frame(height: 106)
                    .background(fieldBackground)
                    .accessibilityLabel("输入文本").accessibilityIdentifier(InterfaceID.toolsInput)
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(tools.mode == .qr ? "二维码预览" : "转换结果").fontWeight(.medium)
                    Spacer()
                    if case .text(let text) = tools.output {
                        Button("用作输入") { tools.input = text }.accessibilityIdentifier("tools.reuse")
                    }
                    Button(tools.copied ? "已复制" : (tools.mode == .qr ? "复制图片" : "复制结果")) {
                        tools.copy()
                    }
                    .disabled(tools.output.pasteboardItem == nil).accessibilityIdentifier(InterfaceID.toolsCopy)
                }.controlSize(.small)
                preview.frame(maxWidth: .infinity).frame(height: 192)
                    .background(fieldBackground)
                    .accessibilityIdentifier(InterfaceID.toolsResult)
            }
            HStack {
                Spacer()
                Button("关闭") { dismiss() }.keyboardShortcut(.cancelAction).accessibilityIdentifier("tools.close")
            }
        }
        .padding(20).frame(width: 540)
        .dialogMovable()
        .onAppear { editing = true }
    }

    @ViewBuilder private var preview: some View {
        switch tools.output {
        case .empty:
            Text(tools.mode == .qr ? "输入或粘贴文字、网址即可生成二维码" : "输入或粘贴文本即可查看结果")
                .foregroundStyle(.secondary)
        case .error(let message):
            Label(message, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
        case .image(let image):
            PageQRImage(image: image, label: "文本二维码").frame(width: 164, height: 164)
                .padding(12).background(.white)
        case .text(let text):
            ScrollView {
                Text(verbatim: text).font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }.padding(10)
        }
    }
}

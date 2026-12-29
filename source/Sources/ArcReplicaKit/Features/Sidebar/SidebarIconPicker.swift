import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI
import UniformTypeIdentifiers

struct SidebarIconPicker: View {
    @ObservedObject var store: BrowserStore
    let title: String
    let subtitle: String?
    let current: JSONValue?
    let defaultTarget: SidebarIconTarget?
    let resetTitle: String
    let apply: (JSONValue?) -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var editing: Bool
    @State private var input = ""
    @State private var showingFiles = false
    @State private var importingFile: URL?
    @State private var imageName: String?
    @State private var draft: JSONValue?
    @State private var imageError: String?
    @State private var shape: String
    @State private var customColor: Color

    init(
        store: BrowserStore, title: String, subtitle: String? = nil, current: JSONValue?,
        defaultTarget: SidebarIconTarget? = nil, resetTitle: String = "恢复默认图标",
        apply: @escaping (JSONValue?) -> Void
    ) {
        self.store = store
        self.title = title
        self.subtitle = subtitle
        self.current = current
        self.defaultTarget = defaultTarget
        self.resetTitle = resetTitle
        self.apply = apply
        _draft = State(initialValue: current)
        _shape = State(initialValue: SolidIcon.shape(in: current))
        _customColor = State(initialValue: Color(hex: SolidIcon.color(in: current) ?? Self.swatches[0].hex))
    }

    private var canApply: Bool {
        draft != current && importingFile == nil && imageError == nil
            && (input.isEmpty || draft != nil)
    }

    private static let symbols: [(name: String, title: String)] = [
        ("star", "星标"), ("heart", "爱心"), ("bookmark", "书签"), ("bolt", "闪电"),
        ("book", "书本"), ("globe", "地球"), ("briefcase", "公文包"), ("curlybraces", "代码"),
        ("music.note", "音乐"), ("camera", "相机"), ("gamecontroller", "游戏"), ("folder", "文件夹"),
        ("house", "主页"), ("paintpalette", "调色板"), ("paperplane", "纸飞机"), ("leaf", "叶子"),
    ]
    private static let emoji = ["📌", "💼", "📚", "📝", "🎵", "💻", "🌱", "🚀"]
    /// Flat tiles follow the rainbow. The title is read by the screen reader and shown as a tooltip.
    private static let swatches: [(hex: String, title: String)] = [
        ("FF3B30", "红色"), ("FF9500", "橙色"), ("FFCC00", "黄色"), ("A8D82B", "黄绿"),
        ("34C759", "绿色"), ("00C7BE", "薄荷"), ("32ADE6", "青色"), ("5AC8FA", "浅蓝"),
        ("007AFF", "蓝色"), ("5856D6", "靛蓝"), ("AF52DE", "紫色"), ("FF2D55", "粉色"),
        ("A2845E", "棕色"), ("8E8E93", "灰色"), ("FFFFFF", "白色"), ("1D1D1F", "黑色"),
    ]

    static func icon(from text: String) -> JSONValue? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if value.count == 1, let first = value.unicodeScalars.first, first.properties.isEmoji,
            first.value > 127 || value.unicodeScalars.contains("\u{20e3}")
        {
            return .object(["emoji_v2": .string(value)])
        }
        if let symbol = NativeSymbolCatalog.systemName(for: value) { return .object(["symbol": .string(symbol)]) }
        // A symbol name made of hex digits, such as `abc`, stays a symbol. Anything else is a color.
        return SolidIcon.normalizedColor(value).map { SolidIcon.icon($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                preview
                    .font(.system(size: 24)).frame(width: 32, height: 32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    if let subtitle { Text(subtitle).foregroundStyle(.secondary).lineLimit(1) }
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                ForEach(Self.symbols, id: \.name) { symbol in
                    choice(.object(["symbol": .string(symbol.name)]), label: symbol.title)
                }
                ForEach(Self.emoji, id: \.self) { emoji in
                    choice(.object(["emoji_v2": .string(emoji)]), label: emoji)
                }
            }
            HStack(spacing: 8) {
                Text("纯色").font(.caption).foregroundStyle(.secondary)
                Picker("形状", selection: $shape) {
                    Text("方形").tag(SolidIcon.square)
                    Text("圆形").tag(SolidIcon.circle)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
                .onChange(of: shape) { _, value in
                    // Changing the shape keeps the color that is being previewed.
                    if let color = SolidIcon.color(in: draft) { draft = SolidIcon.icon(color, shape: value) }
                }
                Spacer(minLength: 0)
                ColorPicker("自定义颜色", selection: $customColor, supportsOpacity: false)
                    .labelsHidden().fixedSize()
                    .accessibilityIdentifier(InterfaceID.sidebarIconColorWell)
                    .onChange(of: customColor) { _, color in
                        guard let hex = Self.hex(from: color) else { return }

                        choose(SolidIcon.icon(hex, shape: shape))
                    }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                ForEach(Self.swatches, id: \.hex) { swatch in
                    choice(
                        SolidIcon.icon(swatch.hex, shape: shape),
                        label: swatch.title + (shape == SolidIcon.circle ? "圆形" : "方块"), size: 18)
                        .accessibilityIdentifier(InterfaceID.sidebarIconSwatch(swatch.hex))
                }
            }
            HStack {
                TextField(
                    "表情、SF Symbol 或色值 #FF6B6B",
                    text: Binding(
                        get: { input },
                        set: { text in
                            choose(text.isEmpty ? current : Self.icon(from: text))
                            input = text
                        })
                )
                .focused($editing).textFieldStyle(.roundedBorder).onSubmit { applySelection() }
                .accessibilityLabel("图标名称或色值")
                .accessibilityIdentifier(InterfaceID.sidebarIconInput)
                Button("更多表情…") {
                    editing = true
                    NSApp.orderFrontCharacterPalette(nil)
                }
            }
            HStack {
                Button("选择图片…") { showingFiles = true }
                if let imageError {
                    Text(imageError).font(.caption).foregroundStyle(.red)
                } else if let name = importingFile?.lastPathComponent ?? imageName {
                    if importingFile != nil { ProgressView().controlSize(.small) }
                    Text(name).foregroundStyle(.secondary).lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            HStack {
                Button(resetTitle) { choose(nil) }.disabled(
                    draft == nil && input.isEmpty && importingFile == nil && imageError == nil)
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("应用") { applySelection() }.keyboardShortcut(.defaultAction)
                    .disabled(!canApply)
            }
        }.padding(20).frame(width: 382)
            .fileImporter(isPresented: $showingFiles, allowedContentTypes: [.image]) { result in
                switch result {
                case .success(let file):
                    input = ""
                    imageName = nil
                    imageError = nil
                    importingFile = file
                case .failure(let error):
                    if (error as NSError).code != NSUserCancelledError { imageError = "无法打开所选文件。" }
                }
            }
            .task(id: importingFile) {
                guard let file = importingFile else { return }
                do {
                    let icon = try await IconImage.importing(file)
                    guard !Task.isCancelled, importingFile == file else { return }
                    draft = icon
                    imageName = file.lastPathComponent
                } catch {
                    guard !Task.isCancelled, importingFile == file else { return }
                    imageError = "无法读取这张图片，请选择其他图片。"
                }
                importingFile = nil
            }
    }

    private func choice(_ icon: JSONValue, label: String, size: CGFloat = 16) -> some View {
        Button {
            choose(icon)
        } label: {
            NativeArcIcon(raw: icon, fallback: "globe", imageSize: size).font(.system(size: 17))
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(
                    draft == icon ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.05),
                    in: RoundedRectangle(cornerRadius: Radius.sm)
                )
                .contentShape(Rectangle())
        }.buttonStyle(.plain).help(label).accessibilityLabel(label)
    }

    @ViewBuilder private var preview: some View {
        if let draft {
            NativeArcIcon(raw: draft, fallback: "globe", imageSize: 32)
        } else {
            switch defaultTarget {
            case .tab(let id):
                if let tab = store.tab(id) {
                    TabGlyph(store: store, tab: tab, favorite: tab.location == .favorite, siteIconOnly: true)
                }
            case .folder, .folderDefault: Image(systemName: "folder")
            case .space(let id):
                if let space = store.state.spaces.first(where: { $0.id == id }) {
                    NativeArcIcon(raw: nil, fallback: space.arcID == nil ? space.icon : "square.stack")
                }
            case nil: Image(systemName: "tag")
            }
        }
    }

    private func applySelection() {
        guard canApply else { return }
        apply(draft)
        dismiss()
    }

    private func choose(_ icon: JSONValue?) {
        importingFile = nil
        imageError = nil
        imageName = nil
        input = ""
        draft = icon
    }

    /// The sRGB hex of a color chosen in the panel, rounded to the stored 8-bit channels.
    static func hex(from color: Color) -> String? {
        guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return nil }

        func channel(_ value: CGFloat) -> String {
            String(format: "%02X", Int((min(max(value, 0), 1) * 255).rounded()))
        }
        return channel(rgb.redComponent) + channel(rgb.greenComponent) + channel(rgb.blueComponent)
    }
}

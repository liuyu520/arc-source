import AppKit
import ArcReplicaDesign
import SwiftUI

/// The same anchors cover a single page, two-way splits and imported split groups.
struct FindPaneBounds: PreferenceKey {
    static var defaultValue: [UUID: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [UUID: Anchor<CGRect>], nextValue: () -> [UUID: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct FindBar: View {
    @ObservedObject var find: PageFind
    @State private var hovering = false

    let pane: CGRect?

    init(store: BrowserStore, pane: CGRect? = nil) {
        find = store.pageFind
        self.pane = pane
    }

    var body: some View {
        GeometryReader { geometry in
            let bounds = CGRect(origin: .zero, size: geometry.size)
            let page = pane ?? bounds
            Canvas { context, _ in
                for fraction in find.result.markers {
                    let y = max(page.minY, min(page.maxY - 2, page.minY + page.height * fraction))
                    context.fill(Path(CGRect(x: page.maxX - 5, y: y, width: 5, height: 2)), with: .color(.orange))
                }
                if let fraction = find.result.currentMarker {
                    let y = max(page.minY, min(page.maxY - 4, page.minY + page.height * fraction))
                    context.fill(Path(CGRect(x: page.maxX - 8, y: y, width: 8, height: 4)), with: .color(.accentColor))
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)

            VStack(spacing: 0) {
                if find.collapsed {
                    Button(action: find.focus) {
                        HStack(spacing: 6) {
                            Image(symbol: .search)
                            Text(find.total > 0 ? count : "查找").monospacedDigit()
                        }.padding(10)
                    }.accessibilityLabel("展开查找")
                } else {
                    controls
                    if find.acrossTabs {
                        tabs
                    } else if find.preview && find.total > 0 {
                        previews
                    }
                }
            }
            .buttonStyle(.plain).font(.system(size: 12))
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.md))
            .shadow(radius: 10)
            .opacity(hovering || find.fieldFocused || find.preview || find.acrossTabs ? 1 : 0.78)
            .onHover { hovering = $0 }
            .padding(.horizontal, 14).padding(.top, ReplicaTheme.pageTopFloatInset)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: placement(in: bounds, page: page))
        }
    }

    // Project WebKit's viewport-relative range into the selected pane, including zoom and split headers.
    func placement(in bounds: CGRect, page: CGRect) -> Alignment {
        guard let match = find.result.matchRect else { return .topTrailing }
        let rect = CGRect(x: page.minX + page.width * match.x, y: page.minY + page.height * match.y,
                          width: page.width * match.width, height: page.height * match.height)
        let height = ReplicaTheme.pageTopFloatInset + (find.preview ? 308 : 48)
        let width: CGFloat = find.collapsed ? 116 : 379
        let right = CGRect(x: bounds.maxX - width, y: 0, width: width, height: height)
        guard right.intersects(rect) else { return .topTrailing }
        return right.offsetBy(dx: -right.minX, dy: 0).intersects(rect) ? .bottomTrailing : .topLeading
    }

    private var count: String { "\(find.index)/\(find.total)" }

    private var controls: some View {
        HStack(spacing: 8) {
            Button(action: find.toggleScope) {
                Image(systemName: find.acrossTabs ? "square.on.square" : "magnifyingglass")
            }
            .help(find.acrossTabs ? "仅查找当前页" : "查找当前 Space 已加载的标签")
            .accessibilityLabel(find.acrossTabs ? "仅查找当前页" : "跨标签页查找")
            FindField(find: find, text: find.query, focusRequest: find.focusRequest)
                .frame(minWidth: 95, maxWidth: .infinity).frame(height: 22)
                .simultaneousGesture(TapGesture().onEnded { find.noteActivity() })
                .help("空格匹配同段，| 表示任选，双引号匹配短语，/表达式/ 使用正则")
            if !find.query.isEmpty {
                Button {
                    find.edit("")
                    find.focus()
                } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .accessibilityLabel("清空查找")
            }
            if !find.acrossTabs {
                if find.total > 0 {
                    Button {
                        find.noteActivity()
                        find.preview.toggle()
                    } label: { Text(count).monospacedDigit() }
                        .accessibilityLabel("第 \(find.index) 个，共 \(find.total) 个匹配，查看上下文")
                        .help("查看匹配上下文")
                } else if !find.message.isEmpty {
                    Text(find.message).foregroundStyle(.red).fixedSize()
                }
                Button { find.move(backward: true) } label: { Image(symbol: .up) }
                    .accessibilityLabel("上一个匹配").disabled(find.query.isEmpty)
                Button { find.move(backward: false) } label: { Image(symbol: .down) }
                    .accessibilityLabel("下一个匹配").disabled(find.query.isEmpty)
            }
            Menu {
                Toggle("按原文查找", isOn: Binding(get: { find.literal }, set: { _ in find.toggleLiteral() }))
                Button("回到查找前的位置并关闭    ⌥Esc") { find.dismiss(restore: true) }
            } label: { Image(systemName: find.literal ? "text.quote" : "ellipsis.circle") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel("查找选项")
            Button { find.dismiss() } label: { Image(symbol: .close) }.accessibilityLabel("关闭查找")
        }
        .padding(.horizontal, 12).padding(.vertical, 9).frame(width: 365)
    }

    private var tabs: some View {
        VStack(spacing: 0) {
            Divider()
            if find.tabHits.isEmpty {
                Text(find.query.isEmpty ? "在当前 Space 的已加载标签中查找" :
                    (find.scanning ? "查找中…" : find.message.isEmpty ? "无结果" : find.message))
                    .foregroundStyle(.secondary).padding(12)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(find.tabHits) { hit in
                                let selected = find.selectedHitID == hit.id
                                Button { find.select(hit) } label: {
                                    HStack {
                                        Text(hit.title).lineLimit(1)
                                        Spacer()
                                        Text("\(hit.count) 处").foregroundStyle(.secondary)
                                    }.padding(9).contentShape(Rectangle())
                                }
                                .background(selected ? Color.accentColor.opacity(0.15) : .clear)
                                .accessibilityAddTraits(selected ? .isSelected : [])
                                .id(hit.id)
                            }
                        }
                    }
                    .frame(height: min(220, CGFloat(find.tabHits.count) * 35))
                    .onChange(of: find.selectedHitID) { _, id in
                        if let id { proxy.scrollTo(id) }
                    }
                }
            }
        }.frame(width: 365)
    }

    private var previews: some View {
        let offset = find.result.offset
        let snippets = find.result.snippets
        return VStack(spacing: 0) {
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(snippets.indices, id: \.self) { row in
                            let number = offset + row + 1
                            Button { find.jump(to: number) } label: {
                                HStack {
                                    Text("\(number)").monospacedDigit().foregroundStyle(.secondary)
                                    Text(snippets[row]).lineLimit(1).truncationMode(.middle)
                                    Spacer(minLength: 0)
                                }.padding(9).contentShape(Rectangle())
                            }
                            .background(number == find.index ? Color.accentColor.opacity(0.15) : .clear)
                            .id(number)
                        }
                    }
                }
                .frame(height: min(220, CGFloat(snippets.count) * 35))
                .onChange(of: find.index, initial: true) { _, index in proxy.scrollTo(index, anchor: .center) }
            }
            if find.total > 50 {
                HStack {
                    Button("上一组") { find.previews(startingAt: offset - 50) }.disabled(offset == 0)
                    Spacer()
                    Text("\(offset + 1)–\(offset + snippets.count)").monospacedDigit()
                    Spacer()
                    Button("下一组") { find.previews(startingAt: offset + 50) }.disabled(offset + 50 >= find.total)
                }.padding(9)
            }
        }.frame(width: 365)
    }
}

/// Use the field editor for selection and composition, as in the command palette.
private struct FindField: NSViewRepresentable {
    let find: PageFind
    let text: String
    let focusRequest: Int

    func makeCoordinator() -> Coordinator { Coordinator(find) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.placeholderString = "在页面中查找"
        field.setAccessibilityLabel("在页面中查找")
        field.identifier = NSUserInterfaceItemIdentifier("page-find-query")
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.cell?.usesSingleLineMode = true
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        let editor = field.currentEditor() as? NSTextView
        guard editor?.hasMarkedText() != true else { return }
        if field.stringValue != text { field.stringValue = text }
        guard context.coordinator.focusRequest != focusRequest else { return }
        context.coordinator.focusRequest = focusRequest
        DispatchQueue.main.async { [weak field] in
            guard let field, let window = field.window, find.isPresented, find.focusRequest == focusRequest,
                !find.collapsed, window.makeFirstResponder(field),
                let editor = field.currentEditor() as? NSTextView, !editor.hasMarkedText() else { return }
            editor.selectAll(nil)
            find.fieldFocused = true
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        let find: PageFind
        var focusRequest: Int?
        init(_ find: PageFind) { self.find = find }

        func controlTextDidBeginEditing(_ obj: Notification) {
            find.fieldFocused = true
            find.noteActivity()
        }

        func controlTextDidEndEditing(_ obj: Notification) { find.fieldFocused = false }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            if (field.currentEditor() as? NSTextView)?.hasMarkedText() == true {
                find.composing()
                return
            }
            find.edit(field.stringValue)
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
            guard control.currentEditor() === textView, !textView.hasMarkedText() else { return false }
            switch command {
            case #selector(NSResponder.insertNewline(_:)):
                if find.acrossTabs {
                    find.selectCurrentTabHit()
                } else {
                    find.move(backward: NSEvent.modifierFlags.contains(.shift))
                }
            case #selector(NSResponder.moveUp(_:)): find.move(backward: true)
            case #selector(NSResponder.moveDown(_:)): find.move(backward: false)
            case #selector(NSResponder.cancelOperation(_:)):
                find.dismiss(restore: NSEvent.modifierFlags.contains(.option))
            default: return false
            }
            return true
        }
    }
}

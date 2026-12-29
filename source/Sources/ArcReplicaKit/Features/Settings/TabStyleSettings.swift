import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct TabStyleSettings: View {
    @ObservedObject var store: BrowserStore
    @State private var editing: TabStyleRule?
    @State private var prefix = ""
    @State private var hex = ""
    @State private var icon: JSONValue?
    @State private var choosingIcon = false

    private var rules: [TabStyleRule] { store.state.tabStyleRules ?? [] }
    var body: some View {
        let draft = TabStyleRule(urlPrefix: prefix, backgroundHex: hex, iconPrefix: icon)
        Section("按网址设置标签样式") {
            Text("规则适用于所有 Space。网址匹配多条规则时，使用最长的前缀。背景色和图标前缀可以分别设置。")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(rules) { rule in
                HStack {
                    RoundedRectangle(cornerRadius: Radius.xs)
                        .fill(rule.backgroundColor ?? .clear)
                        .overlay {
                            rule.prefixIcon(size: 14).foregroundStyle(rule.foregroundColor ?? .primary)
                        }
                        .frame(width: 24, height: 22)
                    Text(rule.urlPrefix).lineLimit(1).truncationMode(.middle).help(rule.urlPrefix)
                    Spacer()
                    Button("编辑") { edit(rule) }.accessibilityLabel("编辑样式 \(rule.urlPrefix)")
                    Button("删除") {
                        if store.change({ $0.tabStyleRules?.removeAll { $0.id == rule.id } }),
                            editing?.id == rule.id
                        {
                            edit(nil)
                        }
                    }.accessibilityLabel("删除样式 \(rule.urlPrefix)")
                }
            }
            TextField("网址前缀", text: $prefix, prompt: Text("https://example.com/work/"))
                .accessibilityLabel("网址前缀")
            HStack {
                TextField("标签背景色", text: $hex, prompt: Text("#RRGGBB（可选）"))
                    .accessibilityLabel("标签背景色")
                ColorPicker("选取标签背景色", selection: colorSelection, supportsOpacity: false)
                    .labelsHidden().accessibilityLabel("选取标签背景色")
            }
            LabeledContent("图标前缀") {
                if let icon { NativeArcIcon(raw: icon, fallback: "tag").accessibilityHidden(true) }
                Button("选择图标前缀…") { choosingIcon = true }
            }
            let duplicate = rules.contains { $0.id == draft?.id && $0.id != editing?.id }
            let stale = editing.map { !rules.contains($0) } ?? false
            if duplicate {
                Text("这个网址前缀已有规则。可在列表中编辑。").font(.caption).foregroundStyle(.secondary)
            } else if stale {
                Text("原规则已更改，请重新选择要编辑的规则。").font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Button(editing == nil ? "添加样式规则" : "保存样式修改") {
                    if let draft { save(draft) }
                }.disabled(draft == nil || draft == editing || duplicate || stale)
                if editing != nil { Button("取消编辑") { edit(nil) } }
            }
        }
        .sheet(isPresented: $choosingIcon) {
            SidebarIconPicker(
                store: store, title: "选择图标前缀", current: icon, resetTitle: "移除图标前缀"
            ) { icon = $0 }.dialogMovable()
        }
    }

    private func edit(_ rule: TabStyleRule?) {
        editing = rule
        prefix = rule?.urlPrefix ?? ""
        hex = rule?.backgroundHex.map { "#" + $0 } ?? ""
        icon = rule?.iconPrefix
    }

    private func save(_ rule: TabStyleRule) {
        var updated = rules
        if let editing {
            guard let index = updated.firstIndex(of: editing) else { return }
            updated[index] = rule
        } else {
            updated.append(rule)
        }
        if store.change({ $0.tabStyleRules = updated }) { edit(nil) }
    }

    private var colorSelection: Binding<Color> {
        Binding(
            get: { Color(hex: SpaceThemeColor.normalizedHex(hex) ?? "DBD4EF") },
            set: { color in
                guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
                func byte(_ component: CGFloat) -> Int { Int((min(1, max(0, component)) * 255).rounded()) }
                hex = String(
                    format: "#%02X%02X%02X", byte(rgb.redComponent), byte(rgb.greenComponent),
                    byte(rgb.blueComponent))
            })
    }
}

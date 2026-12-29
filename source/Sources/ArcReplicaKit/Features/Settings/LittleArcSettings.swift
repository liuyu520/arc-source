import ArcReplicaCore
import SwiftUI

struct LittleArcSettings: View {
    @ObservedObject var store: BrowserStore

    // Keep nil distinct from a local override so Undo can restore inherited Arc preferences.
    private func setting<Value>(
        _ path: WritableKeyPath<BrowserState, Value?>, effective: KeyPath<BrowserState, Value>, _ message: String
    ) -> Binding<Value> {
        Binding(
            get: { store.state[keyPath: effective] },
            set: { value in
                let previous = store.state[keyPath: path]
                if store.change({ $0[keyPath: path] = value }) {
                    store.offerSettingsUndo(message) { $0[keyPath: path] = previous }
                }
            })
    }

    var globalShortcut: Binding<Bool> {
        setting(\.littleArcGlobalShortcut, effective: \.usesGlobalLittleArcShortcut, "已更新 Little Arc 全局快捷键")
    }
    var modifierClick: Binding<Bool> {
        setting(\.littleArcModifierClick, effective: \.usesLittleArcModifierClick, "已更新 Little Arc 点击方式")
    }
    var externalLinks: Binding<Bool> {
        setting(\.littleArcExternalLinks, effective: \.opensExternalLinksInLittleArc, "已更新外部链接的打开方式")
    }
    var archiveInterval: Binding<TabArchiveInterval> {
        setting(\.littleArcArchiveInterval, effective: \.littleArcInterval, "已更新 Little Arc 归档时间")
    }

    var body: some View {
        let shortcut = BrowserCommands.definition(.littleArc).effectiveShortcut(in: store.state).display
        Section("Little Arc") {
            Text("多个网页在同一小窗中横向排列。按 ⌘O 将当前标签移入 Space。")
                .font(.callout).foregroundStyle(.secondary)
            Toggle(
                shortcut.isEmpty ? "在任意应用中打开 Little Arc（未设置快捷键）" : "在任意应用中按 \(shortcut) 打开 Little Arc",
                isOn: globalShortcut
            ).disabled(shortcut.isEmpty).accessibilityIdentifier(InterfaceID.littleArcGlobal)
            if let warning = store.littleArcShortcutWarning {
                Text(warning).font(.caption).foregroundStyle(.secondary)
            }
            Toggle(
                "按住 ⌥⌘ 点击链接时在 Little Arc 中打开",
                isOn: modifierClick
            ).accessibilityIdentifier(InterfaceID.littleArcClick)
            Toggle(
                "在 Little Arc 中打开来自其他应用的链接",
                isOn: externalLinks
            ).accessibilityIdentifier(InterfaceID.littleArcExternal)
            Picker(
                "Little Arc 闲置后自动归档",
                selection: archiveInterval
            ) {
                ForEach(TabArchiveInterval.allCases.filter {
                    $0 != .twentySeconds || $0 == store.state.littleArcInterval
                }, id: \.self) { interval in
                    Text(ProfileSettings.intervalLabel(interval.hours) + (interval == .sixHours ? "（默认）" : ""))
                        .tag(interval)
                }
            }.accessibilityIdentifier(InterfaceID.littleArcArchive)
            Text("具体的链接分流规则优先。关闭或自动归档的标签可在「资料库 → 归档」中恢复。")
                .font(.caption).foregroundStyle(.secondary)
        }.toggleStyle(.switch)
    }
}

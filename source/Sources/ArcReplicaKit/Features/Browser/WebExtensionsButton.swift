import AppKit
import SwiftUI
import UniformTypeIdentifiers

@available(macOS 15.4, *)
struct WebExtensionsButton: View, Equatable {
    let store: BrowserStore
    @ObservedObject var host: WebExtensionHost
    let profile: UUID
    let revision: Int
    let measure: ToolbarMeasure
    @State private var anchor = PopupAnchor()
    @State private var managing = false
    @State private var refreshHintProfile: UUID?

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.store === rhs.store && lhs.profile == rhs.profile && lhs.revision == rhs.revision && lhs.measure == rhs.measure
    }

    var body: some View {
        WebExtensionToolbarControls(
            items: host.extensionMenuItems(in: profile),
            pinned: host.pinnedItems(in: profile),
            toolbarWidth: measure.total, leadingWidth: measure.leading, trailingWidth: measure.trailing,
            installing: host.isInstalling,
            failure: host.failure(in: profile),
            glyph: { item, size in
                webExtensionGlyph(
                    item: item,
                    icon: host.icon(for: item.id, in: profile, size: NSSize(width: size, height: size)),
                    size: size)
            },
            chrome: { host.existingScope(in: profile)?.actionChrome(for: $0) ?? WebExtensionActionChrome() },
            shortcut: { host.existingScope(in: profile)?.shortcutLabel(for: $0) ?? "" },
            actions: WebExtensionMenuActions(
                perform: { id, view in host.currentScope(in: profile)?.performAction(id, anchoredTo: view) },
                togglePin: { id in
                    let pinned = host.items(in: profile).first { $0.id == id }?.pinned ?? false
                    perform { try host.setPinned(!pinned, id: id, profile: profile) }
                },
                move: { id, towardPuzzle in
                    perform { try host.movePinned(id, profile: profile, towardPuzzle: towardPuzzle) }
                },
                options: { id, view in
                    host.existingScope(in: profile)?.presentOptionsPage(id, anchoredTo: view)
                },
                remove: { id in
                    if let item = host.items(in: profile).first(where: { $0.id == id }) {
                        confirmRemoval(item)
                    }
                },
                manage: { managing = true },
                install: choosePackage,
                contributions: {
                    host.existingScope(in: profile)?.menuContributions(for: $0) ?? (action: [], commands: [])
                },
                reorder: { ids in perform { try host.reorderPinned(ids, profile: profile) } }),
            bindAnchor: { anchor.view = $0 }
        )
        .sheet(isPresented: $managing, onDismiss: { refreshHintProfile = nil }, content: { management })
    }

    private var management: some View {
        let items = host.items(in: profile)
        let scope = host.currentScope(in: profile)
        return VStack(alignment: .leading, spacing: 14) {
            Text("管理扩展").font(.headline)
            Text("扩展只安装到当前 Profile；请选择可信来源。Chrome 独有或 WebKit 尚未支持的接口可能无法运行。固定后显示在地址栏右侧；停用时先从地址栏拿掉，再次启用后恢复。")
                .foregroundStyle(.secondary)
            if refreshHintProfile == profile { Text("需要刷新页面才能生效。").font(.callout) }
            if let failure = host.failure(in: profile) { Text(failure).foregroundStyle(.red) }
            if items.isEmpty { Text("还没有安装扩展。请从工具栏的扩展菜单安装。").foregroundStyle(.secondary) }
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(item.name)
                        Text(item.version).foregroundStyle(.secondary)
                        Spacer()
                        Button(item.pinned ? "取消固定" : "固定") {
                            perform { try host.setPinned(!item.pinned, id: item.id, profile: profile) }
                        }.help(item.enabled ? "固定到地址栏右侧" : "固定到地址栏，启用后显示")
                        Button(item.enabled ? "停用" : "启用") {
                            perform {
                                if try host.setEnabled(!item.enabled, id: item.id, profile: profile) {
                                    refreshHintProfile = profile
                                }
                            }
                        }
                        Button("移除…") { confirmRemoval(item) }
                    }
                    if item.pinned, !item.enabled {
                        Text("已固定，启用后显示在地址栏右侧").font(.caption).foregroundStyle(.secondary)
                    }
                    if item.enabled, let scope, let error = host.errors[scope.key]?[item.id] {
                        Text(error).font(.caption).foregroundStyle(.red)
                    }
                }
            }
            HStack {
                Spacer()
                Button("完成") { managing = false }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 580)
        .dialogMovable()
    }

    private func choosePackage() {
        let panel = NSOpenPanel()
        panel.title = "安装本地扩展"
        panel.message = "选择含 manifest.json 的目录、manifest.json、ZIP 或 CRX 文件。"
        panel.prompt = "选择扩展"
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.resolvesAliases = false
        panel.allowedContentTypes = [.folder, .json, .zip, UTType(filenameExtension: "crx") ?? .data]
        let selected: (NSApplication.ModalResponse) -> Void = { result in
            guard result == .OK, let url = panel.url else { return }
            Task {
                do { _ = try await host.install(from: url, profile: profile, confirm: confirmInstall) } catch
                { present(error) }
            }
        }
        if let window = anchor.view?.window {
            panel.beginSheetModal(for: window, completionHandler: selected)
        } else {
            panel.begin(completionHandler: selected)
        }
    }

    private func confirmInstall(_ summary: WebExtensionHost.PermissionSummary) -> Bool {
        let alert = NSAlert()
        alert.messageText = "安装“\(summary.name)”？"
        let profileName = store.state.profiles.first { $0.id == profile }?.name ?? "当前 Profile"
        alert.informativeText = "版本：\(summary.version)\n安装到：\(profileName)\n仅安装可信的扩展。以下权限将在此 Profile 内生效。"
        let details =
            (["API 权限："] + (summary.permissions.isEmpty ? ["无"] : summary.permissions)
            + ["", "网站访问："] + (summary.hosts.isEmpty ? ["无"] : summary.hosts)
            + (summary.warnings.isEmpty ? [] : ["", "WebKit 兼容提示："] + summary.warnings)).joined(
                separator: "\n")
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 360, height: 132))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let text = NSTextView(frame: scroll.contentView.bounds)
        text.autoresizingMask = [.width]
        text.isEditable = false
        text.string = details
        scroll.documentView = text
        alert.accessoryView = scroll
        alert.addButton(withTitle: "安装")
        alert.addButton(withTitle: "取消")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func confirmRemoval(_ item: WebExtensionHost.Item) {
        let alert = NSAlert()
        alert.messageText = "移除“\(item.name)”？"
        alert.informativeText = "只移除当前 Profile 中的扩展副本，不会修改原始文件。"
        alert.addButton(withTitle: "取消")
        alert.addButton(withTitle: "移除")
        if alert.runModal() == .alertSecondButtonReturn {
            perform {
                try host.remove(item, profile: profile)
                if managing, item.enabled { refreshHintProfile = profile }
            }
        }
    }

    private func perform(_ operation: () throws -> Void) {
        do { try operation() } catch { present(error) }
    }

    private func present(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.runModal()
    }

    /// Not an `ObservableObject`. A `@StateObject` here was cast as the SwiftUI task
    /// executor and aborted launch.
    private final class PopupAnchor { weak var view: NSView? }
}

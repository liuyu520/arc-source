import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct LittleView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var session: LittleWindowSession
    var body: some View {
        let tab = session.selected
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                LittleToolbar(store: store, session: session, controller: tab.controller, tab: tab)
                    .id(tab.id)
                if session.tabs.count > 1 {
                    LittleTabStrip(store: store, session: session)
                }
            }.background(.regularMaterial)
            if session.isPrivate {
                Text("私密窗口不写入历史和归档。移入 Space 后将使用普通浏览模式。")
                    .font(.caption).foregroundStyle(.secondary).padding(.bottom, 6)
            }
            // Keep the host stable. WebPageHost parks the outgoing view without reloading it.
            BrowserPane(controller: tab.controller)
        }
        .ignoresSafeArea(.container, edges: .top)
    }
}

private struct LittleToolbar: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var session: LittleWindowSession
    @ObservedObject var controller: BrowserSession
    let tab: LittleTab
    private var initialURL: URL? { tab.initialURL }
    @State private var address = ""
    @State private var editing = false
    @FocusState private var addressFocused: Bool

    var body: some View {
        let destination = tab.destination(in: store.state)
        HStack(spacing: 10) {
            BrowserNavigationControls(store: store, session: controller)
            if let destination {
                Text(destination.title).font(.caption.weight(.medium)).lineLimit(1)
                    .frame(maxWidth: 90).fixedSize().padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.quaternary, in: Capsule()).help("来源 Space · \(destination.title)")
            }
            addressField
            HStack(spacing: 4) {
                if let destination {
                    Button {
                        session.promote(to: destination.id)
                    } label: {
                        HStack(spacing: 6) {
                            Text("移入 \(destination.title)").lineLimit(1).truncationMode(.middle)
                            Text("⌘O").font(.caption).foregroundStyle(.secondary)
                        }
                    }.buttonStyle(.plain).keyboardShortcut("o", modifiers: .command)
                        .accessibilityIdentifier(InterfaceID.littleArcPromote)
                }
                Divider().frame(height: 14)
                Menu {
                    ForEach(store.state.spaces) { space in
                        let profile = store.state.profiles.first { $0.id == space.profileID }?.name ?? ""
                        Button("\(space.title) · \(profile)") { session.promote(to: space.id) }
                    }
                } label: {
                    Image(symbol: .down)
                }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                    .keyboardShortcut("o", modifiers: [.command, .shift])
                    .accessibilityLabel("选择目标 Space").help("选择目标 Space · ⇧⌘O")
            }
            .padding(.horizontal, 8).frame(height: 26)
            .background(Surface.field, in: RoundedRectangle(cornerRadius: Radius.sm))
            .disabled(controller.url == nil)
            if !session.isPrivate && session.tabs.count == 1 {
                LittleNewTabButton(store: store, session: session)
            }
        }
        .padding(.leading, 78).padding(.trailing, 10).frame(height: 42)
        .onAppear {
            address = tab.draft ?? (controller.url ?? initialURL)?.absoluteString ?? ""
            if tab.draft != nil || (initialURL == nil && controller.url == nil) { beginEditing() }
        }
        .onChange(of: controller.url) { _, url in
            if !editing, let url { address = url.absoluteString }
        }
        .onChange(of: session.focusRequest) { _, _ in beginEditing() }
        .onChange(of: addressFocused) { _, focused in
            if !focused { editing = false }
        }
    }

    private func beginEditing() {
        if !editing { address = tab.draft ?? (controller.url ?? initialURL)?.absoluteString ?? address }
        editing = true
        DispatchQueue.main.async {
            guard session.selected === tab, !controller.isDisposed else { return }
            addressFocused = true
            DispatchQueue.main.async {
                guard session.selected === tab, addressFocused else { return }
                (session.window.firstResponder as? NSTextView)?.selectAll(nil)
            }
        }
    }

    @ViewBuilder private var addressField: some View {
        if editing || (controller.url == nil && initialURL == nil) {
            TextField("输入网址或搜索", text: Binding(
                get: { address }, set: { address = $0; tab.draft = $0 }))
                .textFieldStyle(.roundedBorder).focused($addressFocused)
                .accessibilityIdentifier(InterfaceID.littleArcAddress)
                .onSubmit {
                    guard let url = store.state.searchURL(address, profileID: controller.profileID) else { return }
                    editing = false
                    tab.draft = nil
                    address = url.absoluteString
                    controller.load(url.absoluteString)
                    controller.restorePageFocus()
                }
                .onExitCommand {
                    tab.draft = nil
                    address = (controller.url ?? initialURL)?.absoluteString ?? ""
                    editing = false
                    controller.restorePageFocus()
                }
        } else {
            let url = controller.url ?? initialURL
            Button(action: beginEditing) {
                HStack(spacing: 5) {
                    Image(symbol: url?.scheme == "https" ? .secure : .search).font(.caption)
                    Text(url?.displayHost ?? url?.absoluteString ?? "输入网址或搜索")
                        .lineLimit(1).truncationMode(.middle)
                }.frame(maxWidth: .infinity).frame(height: 26).contentShape(Rectangle())
            }.buttonStyle(.plain).help(url?.absoluteString ?? "输入网址或搜索")
                .accessibilityIdentifier(InterfaceID.littleArcAddress)
                .background(Surface.field, in: RoundedRectangle(cornerRadius: Radius.sm))
        }
    }
}

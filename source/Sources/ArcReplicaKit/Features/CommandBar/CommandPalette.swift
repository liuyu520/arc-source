import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct CommandPalette: View {
    @ObservedObject var store: BrowserStore
    let mode: PaletteMode
    @State private var query: String
    @State private var selectedIndex = 0
    @State private var hoveredIndex: Int?
    @State private var copiedResultID: String?
    @FocusState private var editingAddress: Bool

    init(store: BrowserStore, mode: PaletteMode, initialQuery: String? = nil) {
        self.store = store
        self.mode = mode
        _query = State(initialValue: initialQuery ?? (mode == .newTab ? "" : store.selectedTab?.url ?? ""))
    }

    struct Result: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let icon: String
        var customIcon: JSONValue? = nil
        /// 结果对应的目标网址；非网址结果为 nil。
        var copyAddress: String? = nil
        let action: () -> Void
    }
    var results: [Result] {
        let limit = 12
        var output: [Result] = []
        var suggestedTabID: UUID?
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let profileID = store.state.currentSpace.profileID
        if trimmed.hasPrefix(">") {
            let filter = String(trimmed.dropFirst()).trimmingCharacters(in: .whitespaces)
            guard store.state.websiteAutomationPaused != true,
                  let rules = store.readIndex.profiles[profileID]?.websiteFillRules else { return [] }
            for key in rules.keys.sorted() {
                guard let rule = rules[key], rule.active else { continue }
                let title = rule.title(at: key)
                guard filter.isEmpty || title.localizedCaseInsensitiveContains(filter) || key.localizedCaseInsensitiveContains(filter)
                else { continue }
                let slot = rule.shortcut.map { " · " + BrowserStore.websiteShortcut($0).display } ?? ""
                output.append(Result(id: "workflow-\(output.count)", title: title,
                    subtitle: "网站自动化 · \(rule.steps.filter(\.isEnabled).count) 步\(slot)", icon: "play.circle") {
                        store.palette = nil
                        store.launchWebsiteRule(key, profile: profileID)
                    })
                if output.count == limit { break }
            }
            return output
        }
        func suggest(
            _ id: String, _ title: String, _ subtitle: String, _ icon: String,
            opening address: @autoclosure @escaping () -> String
        ) {
            output.append(
                Result(id: id, title: title, subtitle: subtitle, icon: icon) {
                    _ = store.open(address(), replace: mode == .navigate)
                })
        }
        if let match = store.state.matchingSiteSearch(trimmed, profileID: profileID), !match.terms.isEmpty {
            suggest("site-search", "在\(match.site.title)中搜索", match.terms, "magnifyingglass", opening: query)
        }
        if let image = InstantLink.imageQuery(in: trimmed), let url = InstantLink.imageURL(image) {
            suggest("instant-image", "图片 \(image)", "打开图片搜索", "photo", opening: url.absoluteString)
        }
        let trip = InstantLink.flights(in: trimmed)
        if let trip, let url = InstantLink.flightURL(from: trip.from, to: trip.to) {
            suggest(
                "instant-flights", "航班 从\(trip.from)到\(trip.to)", "打开航班搜索，不订票", "airplane",
                opening: url.absoluteString)
        }
        if trip == nil, let directions = InstantLink.directions(in: trimmed),
            let map = InstantLink.mapURL(from: directions.from, to: directions.to)
        {
            suggest(
                "instant-directions", "从\(directions.from)到\(directions.to)", "在地图中打开路线", "arrow.right",
                opening: map.absoluteString)
        }
        if !trimmed.isEmpty {
            let url = mode == .newTab ? store.state.searchURL(query) : nil
            let plan = url.map { store.openPlan(for: $0, from: store.state.currentSpaceID) }
            suggestedTabID = plan?.tabID
            let space = plan.flatMap { plan in store.state.spaces.first { $0.id == plan.spaceID } }
            let subtitle: String = {
                if plan?.littleArc == true { return "路由到 Little Arc" }
                if let id = suggestedTabID, let tab = store.tab(id) {
                    return "切换到已有标签 · \(store.searchTabDetail(tab, in: space?.id))"
                }
                if let space, space.id != store.state.currentSpaceID { return "路由到 \(space.title)" }
                return "打开网址或搜索"
            }()
            output.append(
                Result(
                    id: "navigate", title: query, subtitle: subtitle,
                    icon: suggestedTabID == nil ? "arrow.up.right" : "rectangle.on.rectangle",
                    copyAddress: url?.absoluteString
                ) {
                    if let opened = store.open(query, replace: mode == .navigate),
                        opened == plan?.tabID
                    {
                        store.revealSearchSelection(opened)
                    }
                })
            if let url, plan?.littleArc != true, mode == .newTab, store.openInLittleArc != nil,
                let host = url.displayHost
            {
                output.append(
                    Result(
                        id: "little-arc", title: "在 Little Arc 打开", subtitle: host,
                        icon: "macwindow", copyAddress: url.absoluteString
                    ) {
                        store.openInLittleArc?(
                            URLRequest(url: url), store.state.currentSpace.profileID, store.state.currentSpaceID)
                        store.palette = nil
                    })
            }
        }
        var tabURLs = Set<String>()
        if let id = suggestedTabID, let tab = store.tab(id) { tabURLs.insert(tab.url) }
        for tab in store.paletteTabs(matching: query, excluding: suggestedTabID) {
            tabURLs.insert(tab.url)
            let context = store.searchTabDetail(tab)
            output.append(
                Result(
                    id: tab.id.uuidString, title: tab.title,
                    subtitle: context, icon: "globe", customIcon: tab.arcIcon,
                    copyAddress: tab.url
                ) {
                    store.select(tab.id)
                    store.revealSearchSelection(tab.id)
                    store.palette = nil
                })
        }
        for entry in store.historyEntries(
            query: trimmed, limit: min(4, limit - output.count), excluding: tabURLs)
        {
            output.append(
                Result(
                    id: "history-" + entry.id.uuidString,
                    title: entry.title.isEmpty ? entry.url : entry.title,
                    subtitle: "历史 · \(entry.url)", icon: "clock", copyAddress: entry.url
                ) {
                    _ = store.open(entry.url)
                })
        }
        for command in BrowserCommands.definitions {
            if output.count == limit { return output }
            guard command.inPalette,
                query.isEmpty
                    || (command.title + " " + command.keywords).localizedCaseInsensitiveContains(query),
                store.canPerform(command.id)
            else { continue }
            output.append(
                Result(
                    id: command.id.rawValue, title: command.title, subtitle: command.keywords,
                    icon: command.icon.rawValue
                ) {
                    store.palette = nil
                    store.perform(command.id)
                })
        }
        for space in store.state.spaces
        where !query.isEmpty && space.title.localizedCaseInsensitiveContains(query) {
            if output.count == limit { break }
            output.append(
                Result(
                    id: space.id.uuidString, title: space.title, subtitle: "切换 Space", icon: space.icon,
                    customIcon: space.arcIcon
                ) {
                    store.switchSpace(space.id)
                    store.palette = nil
                })
        }
        return output
    }
    var body: some View {
        Group {
            if case .editAddress(let tabID, _) = mode {
                addressEditor(for: tabID)
            } else {
                searchResults
            }
        }
        .frame(width: 590).background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.xxl))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.xxl).stroke(Surface.edge)
        )
        .shadow(DropShadow.panel)
        .onExitCommand { store.palette = nil }
    }

    private var editedURL: URL? {
        let joinedAddress = query.components(separatedBy: .newlines).joined()
        guard case .navigation(let url) = InputResolver.parse(joinedAddress) else { return nil }
        return url
    }

    private func addressEditor(for tabID: UUID) -> some View {
        let valid = editedURL != nil
        return VStack(alignment: .leading, spacing: 12) {
            Text(BrowserCommands.definition(.editAddress).title).font(.headline)
            TextEditor(text: $query)
                .font(.system(size: 14, design: .monospaced))
                .textContentType(.URL).autocorrectionDisabled()
                .focused($editingAddress)
                .accessibilityLabel("当前网址")
                .scrollContentBackground(.hidden)
                .padding(8).frame(height: 160)
                .background(.background, in: RoundedRectangle(cornerRadius: Radius.sm))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(.quaternary).allowsHitTesting(
                        false)
                }
            HStack {
                Text(valid || query.isEmpty ? "前往时自动去掉换行（⌘↩）" : "请输入有效网址")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("取消") { store.palette = nil }.keyboardShortcut(.cancelAction)
                Button("前往") {
                    guard store.selectedTab?.id == tabID, let url = editedURL else { return }
                    store.open(url.absoluteString, replace: true)
                }
                .keyboardShortcut(.return, modifiers: .command)
                .buttonStyle(.borderedProminent).disabled(!valid)
            }
        }
        .padding(20)
        .onAppear { DispatchQueue.main.async { editingAddress = true } }
        .onChange(of: store.selectedTab?.id, initial: true) { _, selected in
            if selected != tabID { store.palette = nil }
        }
    }

    private func copyAddress(_ text: String, for id: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        copiedResultID = id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            if copiedResultID == id { copiedResultID = nil }
        }
    }

    private var searchResults: some View {
        let displayed = results
        return VStack(spacing: 0) {
            HStack(spacing: 13) {
                Image(symbol: .search).font(.system(size: 19)).foregroundStyle(.secondary)
                SiteSearchTabCatcher(
                    query: Binding(
                        get: { query },
                        set: { value in
                            if query != value { selectedIndex = 0 }
                            query = value
                        }), store: store,
                    submit: {
                        let current = results
                        if current.indices.contains(selectedIndex) { current[selectedIndex].action() }
                    },
                    move: { delta in
                        selectedIndex = min(max(0, displayed.count - 1), max(0, selectedIndex + delta))
                    }
                ).frame(maxWidth: .infinity)
                Text("ESC").font(.system(size: 9, weight: .semibold)).foregroundStyle(.tertiary)
            }.padding(22)
            Divider()
            VStack(spacing: 3) {
                ForEach(Array(displayed.enumerated()), id: \.element.id) { index, result in
                    HStack(spacing: 14) {
                        Button {
                            result.action()
                        } label: {
                            HStack(spacing: 14) {
                                NativeArcIcon(raw: result.customIcon, fallback: result.icon).frame(width: 24)
                                    .foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(result.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                                    Text(result.subtitle).font(.system(size: 10)).foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("command-result-\(result.id)")
                        if result.copyAddress != nil {
                            Button {
                                copyAddress(result.copyAddress ?? "", for: result.id)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(symbol: copiedResultID == result.id ? .checkmark : .copy)
                                        .font(.system(size: 10))
                                    Text(copiedResultID == result.id ? "已复制" : "复制地址")
                                }
                                .foregroundStyle(copiedResultID == result.id ? .green : .secondary)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .opacity(index == selectedIndex || hoveredIndex == index ? 1 : 0)
                            .accessibilityLabel("复制地址")
                            .help("复制此网址")
                        }
                        if index == selectedIndex {
                            Image(symbol: .enter).font(.system(size: 11)).foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.horizontal, 15).padding(.vertical, 11)
                    .background(
                        index == selectedIndex ? Fill.subtle : .clear,
                        in: RoundedRectangle(cornerRadius: Radius.sm))
                    .onHover { hovering in
                        hoveredIndex = hovering ? index : (hoveredIndex == index ? nil : hoveredIndex)
                    }
                }
            }.padding(8)
        }
        .onMoveCommand { direction in
            if direction == .down { selectedIndex = min(max(0, displayed.count - 1), selectedIndex + 1) }
            if direction == .up { selectedIndex = max(0, selectedIndex - 1) }
        }
    }
}

/// AppKit delivers text commands to the field that owns the active editor, including Tab.
private struct SiteSearchTabCatcher: NSViewRepresentable {
    @Binding var query: String
    let store: BrowserStore
    let submit: () -> Void
    let move: (Int) -> Void

    final class Field: NSTextField {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            DispatchQueue.main.async { [weak self, weak window] in
                guard let self, let window, self.window === window else { return }
                window.makeFirstResponder(self)
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextField {
        let field = Field()
        field.placeholderString = "搜索、输入网址，或执行命令…"
        field.setAccessibilityLabel("命令栏搜索")
        field.identifier = NSUserInterfaceItemIdentifier("command-palette-query")
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 19)
        field.lineBreakMode = .byTruncatingTail
        field.cell?.usesSingleLineMode = true
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        if field.stringValue != query { field.stringValue = query }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: SiteSearchTabCatcher
        init(_ parent: SiteSearchTabCatcher) { self.parent = parent }

        func controlTextDidChange(_ notification: Notification) {
            if let field = notification.object as? NSTextField { parent.query = field.stringValue }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
            guard let field = control as? NSTextField, field.currentEditor() === textView,
                field.window === textView.window, !textView.hasMarkedText()
            else { return false }
            switch command {
            case #selector(NSResponder.insertTab(_:)):
                guard let match = parent.store.state.matchingSiteSearch(textView.string),
                    textView.string.caseInsensitiveCompare(match.site.keyword) == .orderedSame
                else { return false }
                let range = NSRange(location: 0, length: (textView.string as NSString).length)
                textView.insertText(match.site.keyword + " ", replacementRange: range)
            case #selector(NSResponder.insertNewline(_:)):
                parent.query = textView.string
                parent.submit()
            case #selector(NSResponder.moveDown(_:)): parent.move(1)
            case #selector(NSResponder.moveUp(_:)): parent.move(-1)
            case #selector(NSResponder.cancelOperation(_:)): parent.store.palette = nil
            default: return false
            }
            return true
        }
    }
}

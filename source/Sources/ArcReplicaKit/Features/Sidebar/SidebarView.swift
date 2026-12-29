import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI
import UniformTypeIdentifiers

struct SidebarView: View, Equatable {
    let store: BrowserStore
    // WorkspaceView observes the store. Only these changes affect the sidebar's content and actions.
    private struct Inputs: Equatable {
        let space: UUID
        let selectedEntryID: UUID?
        let secondary: UUID?
        let tabs: [BrowserTab]
        let revision: UInt64
        let playing: Set<UUID>
        let reveal: BrowserStore.SidebarReveal?
        let showsUndo: Bool
        let query: String
        let match: TypeTravelMatch?
        let commandsEnabled: Bool
        let tagFilter: Bool
        let compact: Bool
    }
    private let inputs: Inputs
    @State private var dropTarget: UUID?
    @State private var dragging: UUID?
    @State private var dropHover: Task<Void, Never>?
    /// With「增强对比度」on, the quiet fills step up so they still read.
    @Environment(\.colorSchemeContrast) private var contrast
    var highContrast: Bool { contrast == .increased }

    init(store: BrowserStore, compact: Bool = false) {
        self.store = store
        let state = store.state
        let tab = store.selectedTab
        let groupID = state.activeSplitGroupID ?? tab?.splitGroupID
        let group = groupID.flatMap { store.readIndex.splitGroups[$0] }
        // A split has one list row. Favorite splits are displayed as individual tiles.
        let selectedEntryID = group?.location == .favorite ? tab?.id : group?.id ?? tab?.id
        inputs = Inputs(
            space: state.currentSpaceID, selectedEntryID: selectedEntryID, secondary: state.secondaryTabID,
            tabs: store.visibleTabs, revision: store.sidebarRevision,
            playing: store.playingTabIDs, reveal: store.sidebarReveal,
            showsUndo: store.removedPin?.tab.profileID == store.state.currentSpace.profileID,
            query: store.typeTravelQuery, match: store.typeTravelMatch,
            commandsEnabled: !store.isDisposed && !store.isShuttingDown && !store.isApplyingConfiguration,
            tagFilter: store.sidebarTagFilter, compact: compact)
    }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.store === rhs.store && lhs.inputs == rhs.inputs }
    var selectedEntryID: UUID? { inputs.selectedEntryID }
    var revision: UInt64 { inputs.revision }
    var tagFilter: Bool { inputs.tagFilter }

    // An update to one tab need not rebuild its neighbours' buttons, icons and context menus.
    func sameTabAppearance(_ id: UUID, as old: Self) -> Bool {
        let previous = old.inputs
        return store === old.store && inputs.revision == previous.revision
            && inputs.commandsEnabled == previous.commandsEnabled && inputs.compact == previous.compact
            && (selectedEntryID == id) == (old.selectedEntryID == id)
            && (inputs.secondary == id) == (previous.secondary == id)
            && inputs.playing.contains(id) == previous.playing.contains(id)
            && (inputs.match?.id == id ? inputs.query : nil)
                == (previous.match?.id == id ? previous.query : nil)
    }
    private func targeted(_ id: UUID) -> Binding<Bool> {
        Binding(
            get: { dropTarget == id },
            set: { active in
                if active { dropTarget = id } else if dropTarget == id { dropTarget = nil }
            })
    }
    /// A drop resting on a collapsed folder opens it after a short pause, as in Finder. Leaving the
    /// row, or dropping into it, cancels the pause.
    private func folderTargeted(_ folder: TabFolder) -> Binding<Bool> {
        Binding(
            get: { dropTarget == folder.id },
            set: { inside in
                dropHover?.cancel()
                dropHover = nil
                if inside { dropTarget = folder.id } else if dropTarget == folder.id { dropTarget = nil }
                guard inside, folder.collapsed else { return }
                dropHover = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(600))
                    guard !Task.isCancelled else { return }
                    store.change {
                        if let i = $0.folders.firstIndex(where: { $0.id == folder.id }) {
                            $0.folders[i].collapsed = false
                        }
                    }
                }
            })
    }
    /// Marks `id` as the row a drag lifted, so it stays in place dimmed. SwiftUI has no end-of-drag
    /// callback, so watch for the button coming back up; a drop also clears it.
    private func trackDrag(_ id: UUID) -> NSItemProvider {
        dragging = id
        Task { @MainActor in
            var waited = 0
            // A real drag keeps the button down. Give up after a minute so a lost event cannot
            // leave the row dimmed for good.
            while waited < 500, CGEventSource.buttonState(.combinedSessionState, button: .left) {
                try? await Task.sleep(for: .milliseconds(120))
                waited += 1
            }
            if dragging == id { dragging = nil }
        }
        return NSItemProvider(object: id.uuidString as NSString)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                let brand = AppIdentity.current.displayName
                Text(
                    inputs.compact
                        ? (brand.split(separator: " ").first.map(String.init) ?? brand).lowercased()
                        : brand.lowercased()
                ).font(
                    .system(size: 13, weight: .bold, design: .rounded)
                ).tracking(0.8).lineLimit(1)
                Spacer()
                Menu {
                    Button("新建 Space") { store.perform(.newSpace) }
                    Button("新建文件夹") { store.perform(.newFolder) }
                    Button("设置") { store.perform(.settings) }
                } label: {
                    Image(symbol: .settings)
                }.menuStyle(.borderlessButton).frame(width: 18)
            }.foregroundStyle(Ink.secondary).padding(.horizontal, 17).padding(.top, 42).padding(
                .bottom, 20)
            Button {
                store.perform(.newTab)
            } label: {
                HStack {
                    if inputs.compact {
                        Spacer(minLength: 0)
                        Image(symbol: .search)
                        Spacer(minLength: 0)
                    } else {
                        Image(symbol: .search)
                        Text("搜索任何内容").font(.system(size: TypeScale.body, weight: .medium))
                        Spacer()
                        Text("⌘T").font(.system(size: TypeScale.caption, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(
                                Fill.subtle, in: RoundedRectangle(cornerRadius: Radius.xs, style: .continuous))
                    }
                }.padding(.horizontal, 11).padding(.vertical, 9).foregroundStyle(Ink.tertiary)
                    .background(
                        Surface.field, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                            .strokeBorder(Surface.edge, lineWidth: 0.5)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
            }.buttonStyle(.plain).accessibilityLabel("搜索任何内容, ⌘T")
                .padding(.horizontal, 12).padding(.bottom, 14)
            let favorites = store.visibleTabs.filter { $0.location == .favorite }.sorted {
                ($0.sortIndex ?? Int.max) < ($1.sortIndex ?? Int.max)
            }
            if !favorites.isEmpty {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: inputs.compact ? 44 : 64), spacing: 10)],
                    spacing: 10
                ) {
                    ForEach(favorites) { tab in
                        let style = store.state.tabStyle(for: tab)
                        let selected = selectedEntryID == tab.id
                        let card = RoundedRectangle(cornerRadius: Radius.xxl, style: .continuous)
                        Button {
                            store.selectFromSidebar(tab.id)
                        } label: {
                            // Size lives on the label. A flexible frame here would take the
                            // whole sidebar height and cover the list with this card.
                            TabGlyph(store: store, tab: tab, favorite: true, style: style)
                                .font(.system(
                                    size: TypeScale.headline, weight: selected ? .bold : .semibold, design: .rounded))
                                .foregroundStyle(
                                    Ink.selected(selected, otherwise: style?.foregroundColor ?? Ink.secondary)
                                )
                                .frame(
                                    maxWidth: .infinity, minHeight: inputs.compact ? 46 : 58,
                                    maxHeight: inputs.compact ? 46 : 58)
                                .background { tabSurface(tab, selected: selected, style: style) }
                                .overlay(alignment: .leading) { tabTag(tab, favorite: true) }
                                .clipShape(card)
                                .contentShape(card)
                        }
                        .buttonStyle(.plain)
                        .help(SidebarHoverTip.tab(tab)).accessibilityLabel(tab.title)
                        .accessibilityIdentifier(InterfaceID.sidebarTab(tab.id))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityValue(tabAccessibilityValue(tab, style: style)).contextMenu {
                            tabMenu(tab)
                        }.onDrag { trackDrag(tab.id) }
                        .opacity(dragging == tab.id ? 0.45 : 1)
                    }
                }.padding(.horizontal, 12).padding(.bottom, 16)
            }
            HStack(spacing: 8) {
                NativeArcIcon(raw: store.state.currentSpace.arcIcon, fallback: store.state.currentSpace.icon)
                Text(store.state.currentSpace.title).font(.system(size: TypeScale.callout, weight: .semibold))
                Spacer()
                if !inputs.compact {
                    Text(store.state.profiles.first { $0.id == store.state.currentSpace.profileID }?.name ?? "")
                        .font(.system(size: TypeScale.caption)).foregroundStyle(Ink.quaternary)
                }
            }.foregroundStyle(Ink.secondary).padding(.horizontal, 18).padding(.vertical, 12)
            SidebarList(
                sidebar: self, spaceID: inputs.space, tabs: store.readIndex.tabs, reveal: inputs.reveal,
                dropTarget: dropTarget, dragging: dragging
            ) {
                AnyView(listRow($0).frame(maxWidth: .infinity, alignment: .leading))
            }
            .padding(.horizontal, inputs.compact ? 6 : 8)
            if inputs.showsUndo {
                HStack(spacing: 6) {
                    Text("已移除固定项").font(.caption)
                    Spacer(minLength: 0)
                    Button("撤销") { store.undoRemovedPin() }.accessibilityLabel("撤销移除固定项")
                    Button {
                        store.dismissRemovedPin()
                    } label: {
                        Image(symbol: .close)
                    }
                    .buttonStyle(.plain).accessibilityLabel("关闭撤销提示")
                }
                .padding(.horizontal, 12).padding(.vertical, 5)
            }
            if !store.typeTravelQuery.isEmpty {
                typeTravelCapsule
            }
            Spacer(minLength: 0)
            sidebarFooter
        }
        .simultaneousGesture(
            TapGesture().onEnded {
                store.sidebarKeyboard = true
                // A click takes the rows back from the keyboard.
                store.sidebarFocus.row = nil
            })
    }
    var typeTravelCapsule: some View {
        HStack(spacing: 8) {
            Text(inputs.query).font(.system(size: 12, weight: .semibold, design: .monospaced))
            let match = inputs.match
            VStack(alignment: .leading, spacing: 2) {
                Text(match?.title ?? "没有匹配").font(.system(size: 11)).lineLimit(1)
                if let match, match.kind == .tab, let tab = store.tab(match.id) {
                    Text(store.searchTabDetail(tab)).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            Text("↩").font(.system(size: TypeScale.caption)).foregroundStyle(Ink.quaternary)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Surface.selected, in: Capsule())
        .padding(.horizontal, 12).padding(.bottom, 8)
    }
    func sectionLabel(_ name: String, count: Int) -> some View {
        HStack(spacing: 5) {
            Text(name).tracking(1.3)
            Text("\(count)").opacity(0.5)
        }.font(.system(size: TypeScale.caption, weight: .semibold)).foregroundStyle(Ink.quaternary).padding(
            .horizontal, 12
        ).padding(.vertical, 5)
    }
    var listRows: [SidebarListRow] { SidebarListRow.rows(in: store) }

    /// A folder row is chevron, gap, icon. Its chevron starts flush with the row's leading
    /// edge; children keep the normal row inset, so each level still reads as indented.
    private static let folderChevronWidth: CGFloat = 10
    private static let folderGap: CGFloat = 8
    private static let folderIndent: CGFloat = folderChevronWidth + folderGap
    /// Row content starts this far in. Compact rows use a narrower inset.
    private var rowInset: CGFloat { inputs.compact ? 9 : 12 }

    /// One hairline per open ancestor, under that folder's chevron, so nesting reads at a glance.
    /// It extends into the table's row gap so consecutive children draw one unbroken line.
    @ViewBuilder private func folderRails(_ depth: Int) -> some View {
        if depth > 0 {
            ZStack(alignment: .leading) {
                ForEach(0..<depth, id: \.self) { level in
                    Rectangle().fill(highContrast ? Line.separator : Fill.divider).frame(width: 1)
                        .padding(.vertical, -2)
                        .offset(
                            x: Self.folderIndent * CGFloat(level) + Self.folderChevronWidth / 2)
                }
            }.frame(maxHeight: .infinity).allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    private var pinnedCount: Int { store.visibleTabs.lazy.filter { $0.location == .pinned }.count }

    private func taggedCount(_ location: TabLocation) -> Int {
        store.visibleTabs.filter { $0.location == location && $0.isTagged }.count
    }

    /// 「已标记 N」 beside a section heading. Pressing it leaves only the sidebar's tagged rows.
    func taggedChip(_ count: Int) -> some View {
        let on = tagFilter
        return Button {
            store.sidebarTagFilter.toggle()
        } label: {
            Text("已标记 \(count)")
                .font(.system(size: TypeScale.caption, weight: .medium).monospacedDigit())
                .foregroundStyle(on ? Color.accentColor : Ink.quaternary)
                .padding(.horizontal, 7).padding(.vertical, 1)
                .background(on ? Color.accentColor.opacity(0.14) : Fill.divider, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("已标记 \(count)")
        .accessibilityIdentifier(InterfaceID.sidebarTagFilter)
        .accessibilityAddTraits(on ? .isSelected : [])
        .help(on ? "只显示已标记的标签。点击恢复全部" : "只显示已标记的标签")
    }

    @ViewBuilder private func listRow(_ row: SidebarListRow) -> some View {
        switch row {
        case .pinned:
            HStack(spacing: 8) {
                Button {
                    store.change { state in
                        if let i = state.spaces.firstIndex(where: { $0.id == state.currentSpaceID }) {
                            state.spaces[i].pinnedSectionCollapsed =
                                !(state.spaces[i].pinnedSectionCollapsed ?? false)
                        }
                    }
                } label: {
                    sectionLabel("PINNED", count: pinnedCount)
                }.buttonStyle(.plain)
                let tagged = taggedCount(.pinned)
                if tagged > 0, !inputs.compact { taggedChip(tagged) }
                Spacer(minLength: 0)
            }
        case .empty:
            Text("将常用标签固定在这里").font(.system(size: 11)).foregroundStyle(Ink.quaternary)
                .padding(.horizontal, 13).padding(.vertical, 12)
        case .divider:
            Rectangle().fill(Fill.divider).frame(height: 1).padding(.horizontal, 10).padding(
                .vertical, 13)
        case .today:
            HStack {
                sectionLabel(
                    "TODAY", count: store.visibleTabs.lazy.filter { $0.location == .today }.count)
                let tagged = taggedCount(.today)
                if tagged > 0, !inputs.compact { taggedChip(tagged).padding(.leading, 4) }
                Spacer()
                if !inputs.compact {
                    Button("整理") { store.perform(.tidyTitles) }
                        .disabled(!store.canPerform(.tidyTitles))
                        .font(.system(size: TypeScale.caption)).foregroundStyle(Ink.quaternary)
                        .buttonStyle(.plain).padding(.trailing, 4)
                    Button("清空") { store.perform(.clearToday) }.font(.system(size: TypeScale.caption))
                        .foregroundStyle(Ink.quaternary).buttonStyle(.plain).padding(.trailing, 12)
                }
            }
        case .add:
            Button {
                store.perform(.newTab)
            } label: {
                HStack(spacing: 10) {
                    if inputs.compact {
                        Spacer(minLength: 0)
                        Image(symbol: .add)
                        Spacer(minLength: 0)
                    } else {
                        Image(symbol: .add)
                        Text("新标签页")
                        Spacer()
                        Text("⌘T").font(.system(size: TypeScale.caption))
                    }
                }
                .font(.system(size: TypeScale.body)).foregroundStyle(Ink.tertiary).padding(
                    .horizontal, 12
                ).padding(.vertical, 12)
            }.buttonStyle(.plain).accessibilityLabel("新标签页")
        case .entry(let entry, let depth):
            entryContent(entry).padding(.leading, Self.folderIndent * CGFloat(depth))
                .background(alignment: .leading) { folderRails(depth) }
        }
    }

    private func entryButton<Icon: View>(
        _ title: String, selected: Bool = false,
        action: @escaping () -> Void, @ViewBuilder icon: () -> Icon
    ) -> some View {
        entryButton(title, selected: selected, action: action, icon: icon) {
            EmptyView()
        }
    }

    /// `trailing` sits between the title and the count: a closed folder's summary of its pages.
    private func entryButton<Icon: View, Trailing: View>(
        _ title: String, selected: Bool = false, spacing: CGFloat = 10, weight: Font.Weight = .regular,
        titleInk: Color? = nil, detail: String? = nil, leadingInset: CGFloat? = nil,
        action: @escaping () -> Void,
        @ViewBuilder icon: () -> Icon, @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        let icon = icon()
        let trailing = trailing()
        let inset = rowInset
        let leading = leadingInset ?? inset
        return SidebarHoverReader { hovering in
            Button(action: action) {
                HStack(spacing: spacing) {
                    icon
                    // Folder titles take their own ink; selection still overrides it.
                    if let titleInk, !selected {
                        Text(title).fontWeight(weight).lineLimit(1).foregroundStyle(titleInk)
                    } else {
                        Text(title).fontWeight(selected ? .bold : weight).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    trailing
                    // A quiet count, e.g. how much a collapsed folder is holding.
                    if let detail {
                        Text(detail).font(.system(size: TypeScale.caption, weight: .medium).monospacedDigit())
                            .foregroundStyle(Ink.quaternary)
                    }
                }.font(.system(size: TypeScale.body))
                    .padding(.leading, leading).padding(.trailing, inset).padding(.vertical, 10)
                    .contentShape(Rectangle())
            }.buttonStyle(.plain)
                .foregroundStyle(Ink.selected(selected))
                // The title alone names the row; the detail is read as its value.
                .accessibilityLabel(title)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityValue(detail.map { "\($0) 项" } ?? "")
                .background(
                    hovering && !selected ? Surface.hover : .clear,
                    in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                )
                .motionAnimation(Motion.quick, value: hovering)
        }
    }

    /// A closed folder shows up to three of the pages it holds, so its contents read at a glance.
    /// The first page stays on top where they overlap, and none of it is read as part of the name.
    @ViewBuilder private func folderSummary(_ entries: [SidebarEntry]) -> some View {
        let held = entries.filter { $0.kind == .tab }.prefix(3).compactMap { store.tab($0.id) }
        if !held.isEmpty {
            HStack(spacing: -4) {
                ForEach(Array(held.enumerated()), id: \.element.id) { index, tab in
                    TabGlyph(store: store, tab: tab).font(.system(size: 12))
                        .scaleEffect(0.75).frame(width: 12, height: 12)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.xs, style: .continuous))
                        .zIndex(Double(held.count - index))
                }
            }.accessibilityHidden(true)
        }
    }

    private let folderHelp = "点击折叠或展开。按住 ⌥ 点击会展开或折叠里面的全部子文件夹，双击重命名。"

    /// A plain click folds this folder. ⌥-click folds its whole tree. The second click of a double
    /// click names the folder; the first click already folded it, so that fold is taken back first.
    /// `clickCount` is only right while the click is being dispatched, so an accessibility press
    /// never counts as a double click.
    private func folderClick(_ folder: TabFolder) {
        let event = NSApp.currentEvent
        let option = event?.modifierFlags ?? NSEvent.modifierFlags
        if (event?.clickCount ?? 0) >= 2 {
            store.change {
                if let i = $0.folders.firstIndex(where: { $0.id == folder.id }) {
                    $0.folders[i].collapsed.toggle()
                }
            }
            store.renameFolder(folder.id)
        } else if option.contains(.option) {
            store.toggleFolderTree(folder.id)
        } else {
            store.change {
                if let i = $0.folders.firstIndex(where: { $0.id == folder.id }) {
                    $0.folders[i].collapsed.toggle()
                }
            }
        }
    }
    @ViewBuilder private func folderMenu(_ folder: TabFolder) -> some View {
        Button(BrowserCommands.definition(.changeTabIcon).title) {
            store.iconPicker = SidebarIconRequest(
                id: .folder(folder.id), title: folder.title, current: folder.arcIcon)
        }
        Button("重命名…") { store.renameFolder(folder.id) }
        Divider()
        Button("新建子文件夹…") { store.addSubfolder(in: folder.id) }
        Button("在文件夹里新建标签页") { store.newTab(in: folder.id) }
        Button("在分屏中打开全部标签页") { store.openFolderInSplit(folder.id) }
            .disabled(store.tabsInFolder(folder.id) < 2)
        Divider()
        Button("展开全部") { store.setFolderTreeCollapsed(folder.id, false) }
        Button("折叠全部") { store.setFolderTreeCollapsed(folder.id, true) }
        Divider()
        Button("删除文件夹，保留内容…", role: .destructive) { confirmFolderDeletion(folder, using: store) }
    }

    @ViewBuilder private func entryContent(_ entry: SidebarEntry) -> some View {
        switch entry.kind {
        case .tab:
            if let tab = store.tab(entry.id) { tabRow(tab) }
        case .folder:
            if let folder = store.readIndex.folders[entry.id] {
                let held = folder.collapsed ? store.sidebarEntries(parentID: folder.id) : []
                entryButton(
                    folder.title, spacing: Self.folderGap, weight: .medium, titleInk: .blue,
                    detail: held.isEmpty ? nil : "\(held.count)", leadingInset: 0
                ) {
                    folderClick(folder)
                } icon: {
                    // One chevron that turns, rather than two glyphs that swap.
                    Image(symbol: .forward).font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Ink.quaternary)
                        .rotationEffect(.degrees(folder.collapsed ? 0 : 90))
                        .motionAnimation(Motion.quick, value: folder.collapsed)
                        .frame(width: Self.folderChevronWidth)
                        .accessibilityHidden(true)
                    NativeArcIcon(raw: folder.arcIcon, fallback: folder.collapsed ? "folder" : "folder.fill")
                } trailing: {
                    if !inputs.compact { folderSummary(held) }
                }.contextMenu { folderMenu(folder) }
                    .help(folderHelp)
                    .modifier(SidebarFocusRing(focus: store.sidebarFocus, id: folder.id))
                    .background(
                        dropTarget == folder.id ? Color.accentColor.opacity(0.18) : .clear,
                        in: RoundedRectangle(cornerRadius: Radius.sm)
                    )
                    .onDrop(of: [.text], isTargeted: folderTargeted(folder)) { providers in
                        drop(providers) { $0.move($1, to: folder.spaceID, folderID: folder.id) }
                    }
            }
        case .split:
            if let group = store.readIndex.splitGroups[entry.id] {
                let members = group.tabIDs.compactMap { store.tab($0) }
                let title = group.title ?? members.map(\.title).joined(separator: " / ")
                entryButton(
                    title, selected: selectedEntryID == group.id, action: { store.selectFromSidebar(group.id) }
                ) {
                    Image(symbol: group.horizontal ? .splitHorizontal : .splitVertical)
                }
                .help(SidebarHoverTip.text(title: title, domains: members.compactMap(\.displayHost)))
                .modifier(SidebarFocusRing(focus: store.sidebarFocus, id: group.id))
            }
        case .preserved:
            if let item = store.state.arcItems?.first(where: { $0.id == entry.id }) {
                entryButton(item.title, action: { store.showPreservedItem(item) }) {
                    Image(symbol: .easel)
                }.help("已保留的原 Arc \(item.kind) 项目")
            }
        }
    }

    /// The shared sliding block supplies the list fill. Favorite tiles draw the same color locally.
    private func tabSurface(
        _ tab: BrowserTab, selected: Bool, style: TabStyleRule?, hovering: Bool = false
    ) -> some View {
        let favorite = tab.location == .favorite
        let shape = RoundedRectangle(cornerRadius: favorite ? Radius.xxl : Radius.sm, style: .continuous)
        let ruleColor = style?.backgroundColor
        let fill: Color = {
            if selected { return favorite ? Surface.selectedTab : .clear }
            if let ruleColor { return ruleColor }
            if favorite { return hovering ? Surface.tileHover : Surface.tile }
            return hovering ? Surface.hover : .clear
        }()
        let wash = SidebarTabChrome.tagWash(highContrast: highContrast)
        return shape.fill(fill)
            .overlay {
                if tab.isTagged && !selected && ruleColor == nil {
                    shape.fill(
                        LinearGradient(
                            colors: [wash, wash.opacity(0)],
                            startPoint: .leading,
                            endPoint: favorite ? .bottomTrailing : UnitPoint(x: 0.7, y: 0.5))
                    ).accessibilityHidden(true)
                }
            }
            .motionAnimation(Motion.quick, value: hovering)
            .overlay {
                if selected, let ruleColor {
                    shape.strokeBorder(ruleColor, lineWidth: 1.25)
                }
            }
    }

    @ViewBuilder private func tabTag(_ tab: BrowserTab, favorite: Bool) -> some View {
        if tab.isTagged {
            // Inset into the row, so it sits on the row's own surface instead of the sidebar edge.
            SidebarTagMark(identifier: InterfaceID.sidebarTag(tab.id))
                .frame(width: 4, height: favorite ? 22 : 18)
                .padding(.leading, favorite ? 8 : 4)
                .allowsHitTesting(false)
        }
    }

    private func tabAccessibilityValue(_ tab: BrowserTab, style: TabStyleRule?) -> String {
        var values: [String] = []
        if let style { values.append("网址样式 \(style.urlPrefix)") }
        if tab.isTagged { values.append("已标记") }
        if tab.location == .pinned && tab.suspended { values.append("已关闭，仍固定") }
        return values.joined(separator: "，")
    }

    func tabRow(_ tab: BrowserTab) -> some View {
        let style = store.state.tabStyle(for: tab)
        let selected = selectedEntryID == tab.id
        let ruleInk = style?.foregroundColor
        let ink = Ink.selected(selected, otherwise: ruleInk ?? Ink.secondary)
        let detailInk = Ink.selected(selected, otherwise: ruleInk ?? Ink.tertiary)
        // A closed pinned tab stays in the sidebar as a shortcut to come back to. It reads a step
        // quieter than an open one; the ring on its glyph still says it is closed.
        let resting = !selected && tab.location == .pinned && tab.suspended
        return SidebarHoverReader { hovering in
            HStack(spacing: 0) {
                Button {
                    store.selectFromSidebar(tab.id)
                } label: {
                    HStack(spacing: 10) {
                        TabGlyph(store: store, tab: tab, style: style).font(.system(size: TypeScale.body))
                            .opacity(resting ? 0.6 : 1)
                            .overlay(alignment: .bottomTrailing) {
                                if tab.location == .pinned && tab.suspended {
                                    Circle().strokeBorder(.primary, lineWidth: 1.2)
                                        .background(.background, in: Circle()).frame(width: 7, height: 7)
                                        .offset(x: 2, y: 2).accessibilityHidden(true)
                                }
                            }
                        Text(tab.title).font(
                            .system(size: TypeScale.body, weight: selected ? .bold : .regular)
                        ).lineLimit(1)
                            .foregroundStyle(resting ? detailInk : ink)
                        if inputs.match?.id == tab.id, !inputs.compact {
                            Text(inputs.query).font(
                                .system(size: 9, weight: selected ? .bold : .semibold, design: .monospaced)
                            )
                            .foregroundStyle(detailInk)
                        }
                        Spacer(minLength: 0)
                        if tab.isMuted {
                            Image(symbol: .muted).font(.system(size: 9))
                                .foregroundStyle(detailInk)
                                .help("标签已静音")
                                .accessibilityLabel("\(tab.title) 已静音")
                        } else if inputs.playing.contains(tab.id) {
                            Image(symbol: .playing).font(.system(size: 9))
                                .foregroundStyle(detailInk)
                                .help("正在播放声音")
                                .accessibilityLabel("\(tab.title) 正在播放声音")
                        }
                        if tab.id == inputs.secondary {
                            Image(symbol: .splitHorizontal).font(.system(size: 10))
                        }
                    }.contentShape(Rectangle())
                        .padding(.leading, inputs.compact ? 9 : 12).padding(.vertical, 10)
                }.buttonStyle(.plain)
                    .accessibilityIdentifier(InterfaceID.sidebarTab(tab.id))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityValue(tabAccessibilityValue(tab, style: style))
                    .help(SidebarHoverTip.tab(tab))
                    .onDrag { trackDrag(tab.id) }
                if !inputs.compact && (tab.location == .today || !tab.suspended) {
                    Button {
                        store.perform(.closeTab, target: tab.id)
                    } label: {
                        // The condensed resting strip is for scanning, not for aiming at small
                        // controls. Hovering expands the row first, then this target returns.
                        Image(symbol: .close).font(.system(size: 9, weight: .semibold)).padding(10)
                            .opacity(hovering || selected ? 0.9 : 0.28)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                        .accessibilityLabel(
                            tab.location == .today ? "归档标签：\(tab.title)" : "关闭页面：\(tab.title)"
                        )
                        .help(tab.location == .today ? "归档" : "关闭页面，保留固定标签")
                }
            }.foregroundStyle(ink)
                .background { tabSurface(tab, selected: selected, style: style, hovering: hovering) }
                .modifier(SidebarFocusRing(focus: store.sidebarFocus, id: tab.id))
        }
        .overlay(alignment: .leading) { tabTag(tab, favorite: false) }
        .contextMenu { tabMenu(tab) }
        .onHover {
            store.scheduleSidebarPreview(tab.id, hovering: $0)
            store.scheduleTaggedHoverSelect(tab.id, hovering: $0, tagged: tab.isTagged)
        }
        .overlay(alignment: .top) {
            if dropTarget == tab.id {
                // A dot where the row's glyph sits, then the line: the drop lands before this row,
                // at this row's own depth.
                HStack(spacing: 0) {
                    Circle().fill(Color.accentColor).frame(width: 6, height: 6)
                    Capsule().fill(Color.accentColor).frame(height: 2).padding(.trailing, 8)
                }.padding(.leading, rowInset - 3)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .onDrop(of: [.text], isTargeted: targeted(tab.id)) { providers in
            drop(providers) { $0.reorder($1, before: tab.id) }
        }
        .opacity(dragging == tab.id ? 0.45 : 1)
    }
    private func command(_ id: BrowserCommandID, for tab: BrowserTab) -> some View {
        let definition = BrowserCommands.definition(id)
        let label = definition.menuLabel(for: tab, in: store.state)
        return Button {
            store.perform(id, target: tab.id)
        } label: {
            if let image = label.image {
                Label {
                    Text(label.title)
                } icon: {
                    Image(nsImage: image).renderingMode(.original)
                }
            } else if definition.featuredMenu {
                Label {
                    Text(label.title)
                } icon: {
                    Image(systemName: definition.icon.rawValue)
                        .symbolRenderingMode(.monochrome)
                        .foregroundStyle(Color.accentColor)
                }
            } else {
                Text(label.title)
            }
        }
        .disabled(!store.canPerform(id, target: tab.id))
    }

    @ViewBuilder func tabMenu(_ tab: BrowserTab) -> some View {
        ForEach(BrowserCommands.linkCommands, id: \.self) { command($0, for: tab) }
        Divider()
        if store.canPerform(.changeTabIcon, target: tab.id) {
            command(.changeTabIcon, for: tab)
        }
        command(.renameTab, for: tab)
        command(.toggleTabTag, for: tab)
        command(.toggleKeepActive, for: tab)
        command(.muteTab, for: tab)
        command(.adjustTabVolume, for: tab)
        ForEach(BrowserCommands.locationCommands(for: tab), id: \.self) { command($0, for: tab) }
        if tab.pinnedURL != nil { command(.resetPinned, for: tab) }
        if store.selectedTab?.id != tab.id { command(.splitWithTab, for: tab) }
        Menu {
            ForEach(store.state.spaces) { space in
                Button(space.title) { store.change { $0.move(tab.id, to: space.id) } }
            }
        } label: {
            Label("移到 Space", systemImage: BrowserSymbol.spaces.rawValue)
        }
        Menu {
            ForEach(store.state.folders.filter { $0.spaceID == store.state.currentSpaceID }) { folder in
                Button(folder.title) {
                    store.change { $0.move(tab.id, to: folder.spaceID, folderID: folder.id) }
                }
            }
        } label: {
            Label("移到文件夹", systemImage: BrowserSymbol.folder.rawValue)
        }
        Divider()
        if tab.location != .today && tab.suspended {
            Button("重新打开") { store.selectFromSidebar(tab.id) }
        } else {
            command(.closeTab, for: tab)
        }
        if tab.location != .today {
            Button("移除固定项", role: .destructive) { store.perform(.deleteTab, target: tab.id) }
        }
    }
    func drop(_ providers: [NSItemProvider], action: @escaping (inout BrowserState, UUID) -> Void) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: NSString.self) { item, _ in
            guard let value = item as? String, let id = UUID(uuidString: value) else { return }
            Task { @MainActor in
                dragging = nil
                store.change { action(&$0, id) }
            }
        }
        return true
    }
    func confirmDeleteSpace(_ space: Space) {
        confirmSpaceDeletion(space, using: store)
    }
}

/// What deleting the folder does to what sits directly inside it. Nothing is closed.
func folderDeletionMessage(tabs: Int, folders: Int, topLevel: Bool) -> String {
    let destination = topLevel ? "侧栏顶层" : "上一级"
    switch (tabs, folders) {
    case (0, 0): return "这个文件夹是空的。"
    case (let tabs, 0): return "其中 \(tabs) 个标签会移到\(destination)，不会被关闭。"
    case (0, let folders): return "其中 \(folders) 个子文件夹会移到\(destination)，里面的内容保持不动。"
    case (let tabs, let folders):
        return "其中 \(tabs) 个标签和 \(folders) 个子文件夹会移到\(destination)，不会被关闭。"
    }
}

@MainActor
func confirmFolderDeletion(_ folder: TabFolder, using store: BrowserStore) {
    let contents = store.state.folderContents(folder.id)
    let alert = NSAlert()
    alert.messageText = "删除「\(folder.title)」？"
    alert.informativeText = folderDeletionMessage(
        tabs: contents.tabs, folders: contents.folders, topLevel: folder.parentID == nil)
    alert.addButton(withTitle: "删除")
    alert.addButton(withTitle: "取消")
    if alert.runModal() == .alertFirstButtonReturn { store.change { $0.deleteFolder(folder.id) } }
}

/// Copy for a sidebar hover tip: the row title, then each site's domain, then an action hint.
/// The domain is `URL.displayHost` — never the path, query or fragment.
enum SidebarHoverTip {
    /// Kept as its own sentence so the closed-pin check can find it inside the longer tip.
    static let closedPinHint = "右键菜单即可移除固定"

    static func tab(_ tab: BrowserTab) -> String {
        let hint = tab.location == .pinned && tab.suspended ? closedPinHint : nil
        return text(title: tab.title, domains: [tab.displayHost].compactMap { $0 }, hint: hint)
    }

    static func text(title: String, domains: [String], hint: String? = nil) -> String {
        var lines = [title]
        if let domain = domainLine(domains, title: title) { lines.append(domain) }
        if let hint, !hint.isEmpty { lines.append(hint) }
        return lines.joined(separator: "\n")
    }

    /// Distinct hosts, in the order given. A single host that already is the title is left out.
    static func domainLine(_ domains: [String], title: String) -> String? {
        var seen = Set<String>()
        var unique: [String] = []
        for raw in domains {
            let host = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !host.isEmpty else { continue }
            guard seen.insert(host.lowercased()).inserted else { continue }
            unique.append(host)
        }
        guard !unique.isEmpty else { return nil }
        let line = unique.joined(separator: " · ")
        if unique.count == 1, line.caseInsensitiveCompare(title) == .orderedSame { return nil }
        return line
    }
}

/// Row-local hover state. SidebarView is Equatable and rebuilt from store inputs, so hover
/// lives in this child view and never invalidates the rest of the list.
struct SidebarHoverReader<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content
    @State private var hovering = false
    var body: some View {
        content(hovering).onHover { hovering = $0 }
    }
}

/// Tag color shared by the sidebar mark and the window check that samples it.
enum SidebarTabChrome {
    static let tagHex = "E0A045"
    static var tagNSColor: NSColor {
        guard let rgb = SpaceThemeColor.rgb(hex: tagHex) else {
            return NSColor(srgbRed: 224 / 255, green: 160 / 255, blue: 69 / 255, alpha: 1)
        }
        return NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
    }
    static var tagColor: Color { Color(nsColor: tagNSColor) }
    /// The warm wash behind a tagged row. Light enough that the title keeps its contrast.
    /// 「增强对比度」asks for a stronger one, the way it does for the other quiet fills.
    static func tagWash(highContrast: Bool) -> Color { tagColor.opacity(highContrast ? 0.28 : 0.16) }
}

/// Opaque leading pill. Clicks pass through so the row behind it still selects.
/// The middle stays solid tag color: the runtime check samples its center pixel.
private final class SidebarTagMarkView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        applyColor()
        setAccessibilityElement(true)
        setAccessibilityLabel("已标记")
    }

    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Fully rounded ends at any size, so the mark is a pill rather than a clipped bar.
    override func layout() {
        super.layout()
        layer?.cornerRadius = min(bounds.width, bounds.height) / 2
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColor()
    }

    fileprivate func applyColor() {
        layer?.backgroundColor = SidebarTabChrome.tagNSColor.cgColor
    }
}

private struct SidebarTagMark: NSViewRepresentable {
    let identifier: String

    func makeNSView(context: Context) -> SidebarTagMarkView {
        let view = SidebarTagMarkView()
        view.setAccessibilityIdentifier(identifier)
        return view
    }

    func updateNSView(_ view: SidebarTagMarkView, context: Context) {
        view.setAccessibilityIdentifier(identifier)
        view.applyColor()
    }
}

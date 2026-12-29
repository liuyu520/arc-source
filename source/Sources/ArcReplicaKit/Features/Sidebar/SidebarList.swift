import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

enum SidebarListRow: Equatable {
    case pinned, empty, divider, today, add
    case entry(SidebarEntry, depth: Int)

    var height: CGFloat {
        switch self {
        case .pinned, .today: 23
        case .divider: 27
        case .empty, .add: 39
        case .entry: 36
        }
    }

    /// The list in display order. Shared by the sidebar and by the store's arrow-key walk, so the
    /// two can never disagree about which rows are on screen.
    @MainActor
    static func rows(in store: BrowserStore) -> [SidebarListRow] {
        let taggedOnly = store.sidebarTagFilter
        // With「已标记」on, a row stays only if it is a tagged tab or leads down to one, and every
        // folder on the way is open so those rows can be seen.
        func shows(_ entry: SidebarEntry) -> Bool {
            guard taggedOnly else { return true }
            switch entry.kind {
            case .tab: return store.tab(entry.id)?.isTagged == true
            case .folder: return store.sidebarEntries(parentID: entry.id).contains { shows($0) }
            case .split:
                return store.readIndex.splitGroups[entry.id]?.tabIDs.contains {
                    store.tab($0)?.isTagged == true
                } == true
            case .preserved: return false
            }
        }
        var rows: [SidebarListRow] = [.pinned]
        func append(_ entries: [SidebarEntry], depth: Int = 0) {
            for entry in entries {
                guard shows(entry) else { continue }
                rows.append(.entry(entry, depth: depth))
                if entry.kind == .folder,
                    taggedOnly || store.readIndex.folders[entry.id]?.collapsed == false
                {
                    append(store.sidebarEntries(parentID: entry.id), depth: depth + 1)
                }
            }
        }
        if store.state.currentSpace.pinnedSectionCollapsed != true { append(store.sidebarEntries()) }
        if !taggedOnly, !store.visibleTabs.contains(where: { $0.location == .pinned }) {
            rows.append(.empty)
        }
        rows.append(contentsOf: [.divider, .today])
        append(store.sidebarEntries(location: .today))
        rows.append(.add)
        return rows
    }

    /// How `new` differs from `old` when a single run of rows was added or taken out and nothing
    /// else moved, which is what a folder opening or closing looks like. nil for any other change.
    static func change(from old: [SidebarListRow], to new: [SidebarListRow]) -> SidebarRowChange? {
        var head = 0
        while head < old.count, head < new.count, old[head] == new[head] { head += 1 }
        var tail = 0
        while tail < old.count - head, tail < new.count - head,
            old[old.count - 1 - tail] == new[new.count - 1 - tail]
        {
            tail += 1
        }
        let gone = old.count - head - tail
        let added = new.count - head - tail
        if added > 0, gone == 0 { return .inserted(IndexSet(integersIn: head..<(head + added))) }
        if gone > 0, added == 0 { return .removed(IndexSet(integersIn: head..<(head + gone))) }
        return nil
    }
}

enum SidebarRowChange {
    /// Indexes in the new list.
    case inserted(IndexSet)
    /// Indexes in the list before the change.
    case removed(IndexSet)

    var count: Int {
        switch self {
        case .inserted(let indexes), .removed(let indexes): indexes.count
        }
    }
}

/// The selected row's well. The list draws it once, under its rows, so it can travel from the row
/// selection left to the row it moved to. Shape, fill and shadow are the row's own tokens.
struct SidebarSelectionBlock: View {
    var body: some View {
        RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
            .fill(Surface.selectedTab)
            .shadow(DropShadow.row)
    }
}

struct SidebarList: NSViewRepresentable {
    let sidebar: SidebarView
    let spaceID: UUID
    let tabs: [UUID: BrowserTab]
    let reveal: BrowserStore.SidebarReveal?
    let dropTarget: UUID?
    /// The row a drag lifted. It stays in place, dimmed, until the drag ends.
    let dragging: UUID?
    let content: (SidebarListRow) -> AnyView

    func makeNSView(context: Context) -> SidebarListHost { SidebarListHost() }
    func updateNSView(_ view: SidebarListHost, context: Context) { view.display(self) }
}

private enum SidebarPosition {
    case bottom
    case offset(CGFloat)
}

final class SidebarListHost: NSView {
    // Keep the active Space and the two most recently visited lists. Only their visible
    // cells exist. Remember scroll positions independently when an older list is evicted.
    private var recent: [SidebarScrollView] = []
    private var positions: [UUID: SidebarPosition] = [:]
    private var lastReveal: BrowserStore.SidebarReveal?

    func display(_ list: SidebarList) {
        defer {
            if let request = list.reveal, request != lastReveal { recent.last?.reveal(request.row) }
            lastReveal = list.reveal
        }
        if let active = recent.last, active.list?.spaceID == list.spaceID {
            active.display(list)
            return
        }
        if let old = recent.last, let id = old.list?.spaceID {
            positions[id] = old.position
            old.isHidden = true
        }
        let next: SidebarScrollView
        if let index = recent.firstIndex(where: { $0.list?.spaceID == list.spaceID }) {
            next = recent.remove(at: index)
        } else {
            if recent.count == 3 { recent.removeFirst().removeFromSuperview() }
            next = SidebarScrollView()
            next.frame = bounds
            next.autoresizingMask = [.width, .height]
            addSubview(next)
        }
        recent.append(next)
        next.pending = positions[list.spaceID] ?? .bottom
        next.isHidden = false
        next.display(list)
        next.needsLayout = true
    }
}

/// AppKit recycles the visible cells. Their SwiftUI content owns the same buttons, menus and
/// drop targets as the rest of the sidebar. No page or offscreen tab needs a view to measure a row.
private final class SidebarScrollView: NSScrollView, NSTableViewDelegate, NSTableViewDataSource {
    private let table = NSTableView()
    /// The selected row's well, shared by the whole list. It lives in the clip view under the rows,
    /// so it scrolls with them and is cut off by the list's edges like any row.
    private let block = NSHostingView(rootView: SidebarSelectionBlock())
    private(set) var list: SidebarList?
    private var rows: [SidebarListRow] = []
    var pending: SidebarPosition?
    /// Rows are still sliding in or out and the list's height is still changing.
    private var settling = false
    /// The folders that were open the last time this list was brought up to date.
    private var openFolders: Set<UUID> = []
    /// How long a row change and the selected well's travel take.
    private static let rowAnimation: TimeInterval = 0.22
    private static var reducesMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    private static let cellID = NSUserInterfaceItemIdentifier("SidebarCell")

    init() {
        super.init(frame: .zero)
        drawsBackground = false
        hasVerticalScroller = true
        setAccessibilityIdentifier(InterfaceID.sidebarScroll)
        autohidesScrollers = true
        let column = NSTableColumn(identifier: Self.cellID)
        column.resizingMask = .autoresizingMask
        column.minWidth = 0
        table.addTableColumn(column)
        table.headerView = nil
        table.style = .plain
        table.backgroundColor = .clear
        table.intercellSpacing = NSSize(width: 0, height: 3)
        table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
        table.autoresizingMask = [.width]
        table.selectionHighlightStyle = .none
        table.focusRingType = .none
        table.delegate = self
        table.dataSource = self
        documentView = table
        block.frame = .zero
        block.autoresizingMask = [.width]
        block.identifier = NSUserInterfaceItemIdentifier(InterfaceID.sidebarSelectionBlock)
        contentView.addSubview(block, positioned: .below, relativeTo: table)
        table.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification, object: table, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.keepPositionWhileRowsMove() }
        }
    }

    required init?(coder: NSCoder) { nil }

    func display(_ next: SidebarList) {
        let old = list
        guard
            old?.sidebar != next.sidebar || old?.dropTarget != next.dropTarget
                || old?.dragging != next.dragging
        else { return }
        list = next
        if old?.sidebar.store !== next.sidebar.store || old?.sidebar.revision != next.sidebar.revision
            || old?.sidebar.tagFilter != next.sidebar.tagFilter
        {
            let updated = next.sidebar.listRows
            if rows != updated {
                pending = pending ?? position
                replaceRows(with: updated)
                needsLayout = true
                return
            }
        }
        placeSelection(next, animated: true)
        rehostVisible(next, comparing: old)
        rememberOpenFolders()
    }

    /// Give the rows on screen their current content. Against `old`, a tab row whose look did not
    /// change is left alone. Without `old`, every row on screen is given its content again, which a
    /// row animation needs: unlike a reload it keeps the cells that were already there.
    private func rehostVisible(_ next: SidebarList, comparing old: SidebarList?) {
        let visible = table.rows(in: table.visibleRect)
        for row in visible.location..<min(NSMaxRange(visible), rows.count) {
            if let old, case .entry(let entry, _) = rows[row], entry.kind == .tab,
                (old.dropTarget == entry.id) == (next.dropTarget == entry.id),
                (old.dragging == entry.id) == (next.dragging == entry.id),
                next.tabs[entry.id] == old.tabs[entry.id],
                next.sidebar.sameTabAppearance(entry.id, as: old.sidebar)
            {
                continue
            }
            guard
                let view = table.view(atColumn: 0, row: row, makeIfNecessary: false)
                    as? NSHostingView<AnyView>
            else { continue }
            view.rootView = next.content(rows[row])
        }
    }

    private func rowIndex(for id: UUID) -> Int? {
        rows.firstIndex {
            if case .entry(let entry, _) = $0 { return entry.id == id }
            return false
        }
    }

    func reveal(_ id: UUID) {
        guard let row = rowIndex(for: id) else { return }
        pending = nil
        table.scrollRowToVisible(row)
    }

    private var overflow: CGFloat { max(0, table.frame.height - contentView.bounds.height) }
    var position: SidebarPosition {
        if let pending { return pending }
        let y = contentView.bounds.origin.y
        return y >= overflow - 4 ? .bottom : .offset(y)
    }

    override func layout() {
        super.layout()
        guard let pending, !isHiddenOrHasHiddenAncestor, contentView.bounds.height > 0, table.frame.height > 0
        else { return }
        // Rows still sliding in or out keep changing the height, so the goal is kept until they settle.
        if !settling { self.pending = nil }
        scrollTo(pending)
    }

    private func scrollTo(_ position: SidebarPosition) {
        let origin: CGFloat
        switch position {
        case .bottom: origin = overflow
        case .offset(let y): origin = min(overflow, max(0, y))
        }
        contentView.scroll(to: NSPoint(x: 0, y: origin))
        reflectScrolledClipView(contentView)
    }

    /// The table's height changes under a row animation. A list resting on its bottom stays there.
    private func keepPositionWhileRowsMove() {
        guard settling, let pending, !isHiddenOrHasHiddenAncestor else { return }
        scrollTo(pending)
    }

    /// A folder opening or closing only moves the rows below it, so the table slides them in or out
    /// instead of redrawing the list. Only that counts: a tab closed, a pin removed, a tab filed into
    /// a folder or a fixture adding rows still reloads, so nothing else changes when its rows land.
    /// A first fill,「减少动态效果」and anything more than one run of rows take the reload too.
    /// Either way the list ends at the scroll position it is restored to.
    private func replaceRows(with updated: [SidebarListRow]) {
        let previous = rows
        rows = updated
        let change = SidebarListRow.change(from: previous, to: updated)
        let toggled = change.map { isFolderToggle($0, to: updated) } ?? false
        if !previous.isEmpty, !updated.isEmpty, toggled, !Self.reducesMotion, let change,
            change.count <= 12
        {
            settling = true
            NSAnimationContext.runAnimationGroup(
                { context in
                    MainActor.assumeIsolated {
                        context.duration = Self.rowAnimation
                        context.allowsImplicitAnimation = true
                        switch change {
                        case .inserted(let indexes):
                            table.insertRows(at: indexes, withAnimation: [.slideDown, .effectFade])
                        case .removed(let indexes):
                            table.removeRows(at: indexes, withAnimation: [.slideUp, .effectFade])
                        }
                        placeSelection(list, animated: true)
                    }
                },
                completionHandler: { [self] in
                    MainActor.assumeIsolated {
                        self.settling = false
                        self.needsLayout = true
                        self.placeSelection(self.list, animated: false)
                    }
                })
            // The rows that were already there kept their cells, so their content has to follow.
            if let list { rehostVisible(list, comparing: nil) }
            rememberOpenFolders()
            return
        }
        table.reloadData()
        // No forced layout here: the rows get their cells in the scroll view's own layout pass, as
        // they always did. Forcing it earlier hands out cells whose content is still being laid out.
        placeSelection(list, animated: false)
        rememberOpenFolders()
    }

    /// True when the change is a folder row opening or closing: the run of rows sits right under a
    /// folder, and that folder's own open flag flipped with this change.
    private func isFolderToggle(_ change: SidebarRowChange, to updated: [SidebarListRow]) -> Bool {
        let first: Int
        switch change {
        case .inserted(let indexes), .removed(let indexes): first = indexes.first ?? 0
        }
        // The list and the view before it read the same store, so "before" is the list's own snapshot.
        guard first > 0, case .entry(let entry, _) = updated[first - 1], entry.kind == .folder,
            let list
        else { return false }
        let isOpen = list.sidebar.store.readIndex.folders[entry.id]?.collapsed == false
        return openFolders.contains(entry.id) != isOpen
    }

    private func rememberOpenFolders() {
        guard let list else { return }
        openFolders = Set(
            list.sidebar.store.readIndex.folders.filter { $0.value.collapsed == false }.keys)
    }

    /// Put the selected row's well on its row. When only the selection moved it travels there from
    /// the row it was on; after the rows themselves moved it is placed.
    private func placeSelection(_ next: SidebarList?, animated: Bool) {
        guard let id = next?.sidebar.selectedEntryID, let target = rowIndex(for: id) else {
            block.isHidden = true
            return
        }
        // AppKit supplies the cell's position and row spacing even before the cell is hosted.
        var frame = table.frameOfCell(atColumn: 0, row: target)
        // Cells can still have their provisional width on first layout or while the divider is moving.
        frame.size.width = contentView.bounds.width
        let travels = !block.isHidden && block.frame != frame && animated && !Self.reducesMotion
        block.isHidden = false
        if travels {
            NSAnimationContext.runAnimationGroup { context in
                MainActor.assumeIsolated {
                    context.duration = Self.rowAnimation
                    context.allowsImplicitAnimation = true
                    block.animator().frame = frame
                }
            }
        } else {
            block.frame = frame
        }
    }

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }
    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat { rows[row].height }
    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool { false }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard let list else { return nil }
        let content = list.content(rows[row])
        if let view = table.makeView(withIdentifier: Self.cellID, owner: self) as? NSHostingView<AnyView> {
            view.rootView = content
            return view
        }
        let view = NSHostingView(rootView: content)
        view.sizingOptions = []
        view.identifier = Self.cellID
        return view
    }
}

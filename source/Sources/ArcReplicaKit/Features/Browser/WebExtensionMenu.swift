import AppKit
import ArcReplicaDesign
import SwiftUI

struct WebExtensionMenuActions {
    var perform: (UUID, NSView) -> Void = { _, _ in }
    var togglePin: (UUID) -> Void = { _ in }
    var move: (UUID, Bool) -> Void = { _, _ in }
    var options: (UUID, NSView) -> Void = { _, _ in }
    var remove: (UUID) -> Void = { _ in }
    var manage: () -> Void = {}
    var install: () -> Void = {}
    var contributions: (UUID) -> (action: [NSMenuItem], commands: [NSMenuItem]) = { _ in ([], []) }
    var reorder: ([UUID]) -> Void = { _ in }
}

/// How many enabled pins fit beside the address field. The rest stay pinned and listed in the menu.
enum WebExtensionPinBudget {
    static let addressGroupFloor: CGFloat = 280
    static let interGroupGaps: CGFloat = 60
    static let puzzleWidth: CGFloat = 28
    static let slotWidth: CGFloat = 28
    static let dividerWidth: CGFloat = 8

    static func visibleCount(total: CGFloat, leading: CGFloat, trailing: CGFloat, pinned: Int) -> Int {
        guard pinned > 0 else { return 0 }
        guard total > 1 else { return pinned }
        let leadingWidth = leading > 0 ? leading : 150
        let trailingWidth = trailing > 0 ? trailing : 64
        let room = total - leadingWidth - trailingWidth - interGroupGaps - addressGroupFloor - puzzleWidth
        guard room > dividerWidth else { return 0 }
        return min(pinned, Int((room - dividerWidth) / slotWidth))
    }
}

/// Live pin order while a toolbar button is dragged. The catalog is written once, on drop.
/// This is not an `ObservableObject`: SwiftUI was treating that object as the `.task`
/// executor and trapping while the window opened.
@available(macOS 15.4, *)
final class PinDragSession {
    private(set) var order: [UUID]?
    var onChange: (([UUID]?) -> Void)?
    private var baseline: [UUID] = []

    func begin(_ ids: [UUID]) {
        guard order == nil else { return }
        baseline = ids
        setOrder(ids)
    }

    func move(_ id: UUID, before target: UUID?) {
        guard var ids = order, let from = ids.firstIndex(of: id) else { return }
        ids.remove(at: from)
        if let target, target != id, let index = ids.firstIndex(of: target) {
            ids.insert(id, at: index)
        } else {
            ids.append(id)
        }
        setOrder(ids)
    }

    /// Returns the dropped order when it changed. The preview stays up until `settle`.
    func finish() -> [UUID]? {
        defer { baseline = [] }
        guard let order else { return nil }
        if order == baseline {
            setOrder(nil)
            return nil
        }
        return order
    }

    func settle() { setOrder(nil) }

    private func setOrder(_ ids: [UUID]?) {
        guard order != ids else { return }
        order = ids
        onChange?(ids)
    }
}

@available(macOS 15.4, *)
func webExtensionGlyph(item: WebExtensionHost.Item, icon: NSImage?, size: CGFloat) -> NSImage {
    let side = NSSize(width: size, height: size)
    let initial = item.name.trimmingCharacters(in: .whitespacesAndNewlines).first.map(String.init) ?? "?"
    let image = NSImage(size: side, flipped: false) { bounds in
        if let icon, icon.size.width > 0, icon.size.height > 0 {
            let scale = min(bounds.width / icon.size.width, bounds.height / icon.size.height)
            let width = icon.size.width * scale
            let height = icon.size.height * scale
            icon.draw(
                in: NSRect(
                    x: bounds.midX - width / 2, y: bounds.midY - height / 2, width: width, height: height))
        } else {
            NSColor.systemIndigo.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 4, yRadius: 4).fill()
            let text = NSAttributedString(
                string: initial,
                attributes: [
                    .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                    .foregroundColor: NSColor.white,
                ])
            let textSize = text.size()
            text.draw(at: NSPoint(x: bounds.midX - textSize.width / 2, y: bounds.midY - textSize.height / 2))
        }
        return true
    }
    image.isTemplate = false
    return image
}

@available(macOS 15.4, *)
struct WebExtensionToolbarControls: View {
    var items: [WebExtensionHost.Item]
    var pinned: [WebExtensionHost.Item]
    var toolbarWidth: CGFloat = 0
    var leadingWidth: CGFloat = 0
    var trailingWidth: CGFloat = 0
    var installing: Bool
    var failure: String?
    var glyph: (WebExtensionHost.Item, CGFloat) -> NSImage
    var chrome: (UUID) -> WebExtensionActionChrome
    var shortcut: (UUID) -> String = { _ in "" }
    var actions: WebExtensionMenuActions
    var bindAnchor: (NSView) -> Void
    @State private var drag = PinDragSession()
    @State private var previewOrder: [UUID]?

    var body: some View {
        let pins = ordered
        let ids = pins.map(\.id)
        let count = WebExtensionPinBudget.visibleCount(
            total: toolbarWidth, leading: leadingWidth, trailing: trailingWidth, pinned: pins.count)
        // The menu button stays the trailing sibling so pinning the first extension does not
        // recreate it and dismiss the open panel.
        HStack(spacing: 0) {
            pinnedStrip(pins.suffix(count), order: ids)
            ExtensionsMenuButton(
                items: items, pinnedIDs: ids, hiddenPinned: pins.count - count,
                installing: installing, failure: failure, glyph: glyph, chrome: chrome,
                shortcut: shortcut, actions: actions, bindAnchor: bindAnchor
            )
            .frame(width: 28, height: 22)
        }
        .fixedSize(horizontal: true, vertical: true)
        .onAppear { drag.onChange = { previewOrder = $0 } }
    }

    private var ordered: [WebExtensionHost.Item] {
        guard let ids = previewOrder else { return pinned }
        let lookup = Dictionary(uniqueKeysWithValues: pinned.map { ($0.id, $0) })
        let included = Set(ids)
        return ids.compactMap { lookup[$0] } + pinned.filter { !included.contains($0.id) }
    }

    private func pinnedStrip(_ visible: ArraySlice<WebExtensionHost.Item>, order: [UUID]) -> some View {
        HStack(spacing: 2) {
            ForEach(visible, id: \.id) { item in
                PinnedExtensionButton(
                    item: item, image: glyph(item, 16), chrome: chrome(item.id),
                    canMoveLeft: item.id != order.first, canMoveRight: item.id != order.last,
                    pinnedOrder: order, drag: drag, actions: actions
                )
                .frame(width: 28, height: 22)
            }
            if !visible.isEmpty {
                Rectangle().fill(Line.separator).frame(width: 1, height: 14).padding(
                    .horizontal, 3)
            }
        }
    }
}

@available(macOS 15.4, *)
private struct PinnedExtensionButton: NSViewRepresentable {
    var item: WebExtensionHost.Item
    var image: NSImage
    var chrome: WebExtensionActionChrome
    var canMoveLeft: Bool
    var canMoveRight: Bool
    var pinnedOrder: [UUID]
    var drag: PinDragSession
    var actions: WebExtensionMenuActions

    func makeNSView(context: Context) -> PinnedExtensionControl {
        let view = PinnedExtensionControl()
        view.actions = actions
        view.drag = drag
        return view
    }

    func updateNSView(_ view: PinnedExtensionControl, context: Context) {
        view.actions = actions
        view.drag = drag
        view.pinnedOrder = pinnedOrder
        view.apply(
            item: item, image: image, chrome: chrome, canMoveLeft: canMoveLeft, canMoveRight: canMoveRight)
    }
}

@available(macOS 15.4, *)
private struct ExtensionsMenuButton: NSViewRepresentable {
    var items: [WebExtensionHost.Item]
    var pinnedIDs: [UUID]
    var hiddenPinned: Int
    var installing: Bool
    var failure: String?
    var glyph: (WebExtensionHost.Item, CGFloat) -> NSImage
    var chrome: (UUID) -> WebExtensionActionChrome
    var shortcut: (UUID) -> String
    var actions: WebExtensionMenuActions
    var bindAnchor: (NSView) -> Void

    func makeNSView(context: Context) -> ExtensionsMenuControl {
        let view = ExtensionsMenuControl()
        view.identifier = NSUserInterfaceItemIdentifier("ArcReplica.Extensions.PopupAnchor")
        bindAnchor(view)
        return view
    }

    func updateNSView(_ view: ExtensionsMenuControl, context: Context) {
        bindAnchor(view)
        view.glyph = glyph
        view.chrome = chrome
        view.shortcut = shortcut
        view.actions = actions
        view.pinnedIDs = pinnedIDs
        view.apply(
            items: items, installing: installing, failure: failure, hiddenPinned: hiddenPinned)
    }

    static func dismantleNSView(_ nsView: ExtensionsMenuControl, coordinator: ()) {
        nsView.closePanel()
    }
}

private class ExtensionHoverControl: NSView {
    private var hovered = false
    var highlighted = false
    var highlightColor: NSColor { .black }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 6
        addTrackingArea(
            NSTrackingArea(
                rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self, userInfo: nil))
    }

    required init?(coder: NSCoder) { nil }

    override func mouseEntered(with event: NSEvent) {
        hovered = true
        refreshFill()
    }

    override func mouseExited(with event: NSEvent) {
        hovered = false
        refreshFill()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(convert(point, from: superview)) ? self : nil
    }

    func refreshFill(pressed: Bool = false) {
        let active = highlighted || pressed
        let color = hovered || active ? highlightColor.withAlphaComponent(active ? 0.12 : 0.06) : .clear
        layer?.backgroundColor = color.cgColor
    }
}

@available(macOS 15.4, *)
private final class PinnedExtensionControl: ExtensionHoverControl {
    var actions = WebExtensionMenuActions()
    var drag: PinDragSession?
    var pinnedOrder: [UUID] = []
    private let icon = NSImageView()
    private let badge = ExtensionBadgeView()
    private var item = WebExtensionHost.Item(id: UUID(), kind: .directory, name: "", version: "")
    private var chrome = WebExtensionActionChrome()
    private var canMoveLeft = false
    private var canMoveRight = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.imageAlignment = .alignCenter
        addSubview(icon)
        addSubview(badge)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    required init?(coder: NSCoder) { nil }

    func apply(
        item: WebExtensionHost.Item, image: NSImage, chrome: WebExtensionActionChrome, canMoveLeft: Bool,
        canMoveRight: Bool
    ) {
        self.item = item
        self.chrome = chrome
        self.canMoveLeft = canMoveLeft
        self.canMoveRight = canMoveRight
        icon.image = image
        icon.alphaValue = chrome.enabled ? 1 : 0.4
        badge.text = chrome.badge
        let label = chrome.label.isEmpty ? item.name : chrome.label
        toolTip = chrome.enabled ? label : "\(item.name) 在当前网页不可用"
        setAccessibilityLabel(item.name)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        icon.frame = NSRect(x: 6, y: 3, width: 16, height: 16)
        let size = badge.intrinsicContentSize
        badge.frame = NSRect(x: bounds.width - size.width, y: 1, width: size.width, height: size.height)
    }

    override func mouseDown(with event: NSEvent) {
        refreshFill(pressed: true)
        guard let window else {
            refreshFill()
            actions.perform(item.id, self)
            return
        }
        let start = event.locationInWindow
        let origin = pinnedOrder
        let draggedID = item.id
        let drag = self.drag
        let actions = self.actions
        let view = self
        var dragging = false
        window.trackEvents(
            matching: [.leftMouseDragged, .leftMouseUp], timeout: .infinity, mode: .eventTracking
        ) { event, stop in
            guard let event else {
                stop.pointee = true
                return
            }
            if event.type == .leftMouseUp {
                stop.pointee = true
                view.refreshFill()
                if dragging {
                    NSCursor.arrow.set()
                    if let ids = drag?.finish() {
                        actions.reorder(ids)
                        drag?.settle()
                    }
                } else if view.window != nil,
                    view.bounds.contains(view.convert(event.locationInWindow, from: nil))
                {
                    actions.perform(draggedID, view)
                }
                return
            }
            let point = event.locationInWindow
            if !dragging, hypot(point.x - start.x, point.y - start.y) < 4 { return }
            if !dragging {
                dragging = true
                drag?.begin(origin)
                NSCursor.closedHand.set()
            }
            drag?.move(draggedID, before: Self.dropTarget(in: window, at: point, excluding: draggedID))
        }
    }

    private static func dropTarget(in window: NSWindow, at point: NSPoint, excluding id: UUID) -> UUID? {
        guard let root = window.contentView else { return nil }
        var found: [PinnedExtensionControl] = []
        var stack = [root]
        while let view = stack.popLast() {
            if let pin = view as? PinnedExtensionControl, pin.item.id != id { found.append(pin) }
            stack.append(contentsOf: view.subviews)
        }
        let ordered = found.sorted {
            $0.convert($0.bounds, to: nil).midX < $1.convert($1.bounds, to: nil).midX
        }
        for pin in ordered where point.x < pin.convert(pin.bounds, to: nil).midX { return pin.item.id }
        return nil
    }

    override func rightMouseDown(with event: NSEvent) {
        let menu = makeExtensionContextMenu(
            item: item, anchor: self, canMoveLeft: canMoveLeft, canMoveRight: canMoveRight, chrome: chrome,
            actions: actions, dismiss: {})
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
    override func accessibilityPerformPress() -> Bool {
        actions.perform(item.id, self)
        return true
    }

}

@available(macOS 15.4, *)
private final class ExtensionsMenuControl: ExtensionHoverControl, NSSearchFieldDelegate, NSPopoverDelegate {
    var actions = WebExtensionMenuActions()
    var glyph: (WebExtensionHost.Item, CGFloat) -> NSImage = { item, _ in
        webExtensionGlyph(item: item, icon: nil, size: 18)
    }
    var chrome: (UUID) -> WebExtensionActionChrome = { _ in WebExtensionActionChrome() }
    var shortcut: (UUID) -> String = { _ in "" }
    var pinnedIDs: [UUID] = []
    private var items: [WebExtensionHost.Item] = []
    private var installing = false
    private var failure: String?
    private var hiddenPinned = 0
    private var rows: [ExtensionMenuRow] = []
    private var selection = 0
    private var popover: NSPopover?
    private var monitor: Any?
    private var search: NSSearchField?
    private var filterNote: NSTextField?
    private let symbol = NSImageView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        symbol.imageScaling = .scaleProportionallyDown
        symbol.image = NSImage(systemSymbolName: "puzzlepiece.extension", accessibilityDescription: "扩展")?
            .withSymbolConfiguration(.init(pointSize: 14, weight: .medium))
        symbol.contentTintColor = NSColor.black.withAlphaComponent(0.65)
        addSubview(symbol)
        toolTip = "扩展"
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("扩展")
    }

    required init?(coder: NSCoder) { nil }

    override var intrinsicContentSize: NSSize { NSSize(width: 28, height: 22) }

    func apply(
        items: [WebExtensionHost.Item], installing: Bool, failure: String?, hiddenPinned: Int
    ) {
        let samePanel = self.items.map(\.id) == items.map(\.id) && self.hiddenPinned == hiddenPinned
        self.items = items
        self.installing = installing
        self.failure = failure
        self.hiddenPinned = hiddenPinned
        if hiddenPinned > 0 {
            toolTip = "扩展，另有 \(hiddenPinned) 个固定项收在菜单里"
        } else {
            toolTip = "扩展"
        }
        if panelIsOpen {
            if samePanel { refreshOpenRows() } else { rebuildOpenPanel() }
        }
    }

    override func layout() {
        super.layout()
        symbol.frame = NSRect(x: 6, y: 3, width: 16, height: 16)
    }

    override func mouseDown(with event: NSEvent) {
        if panelIsOpen { closePanel() } else { openPanel() }
    }
    override func rightMouseDown(with event: NSEvent) { mouseDown(with: event) }
    override func accessibilityPerformPress() -> Bool {
        if panelIsOpen { closePanel() } else { openPanel() }
        return true
    }

    private var panelIsOpen: Bool {
        popover?.isShown == true && popover?.contentViewController?.view.window?.isVisible == true
    }

    private func openPanel() {
        guard window != nil else { return }
        popover?.performClose(nil)
        let content = makeContent()
        let controller = NSViewController()
        controller.view = content
        let popover = NSPopover()
        popover.behavior = .applicationDefined
        popover.animates = false
        popover.delegate = self
        popover.contentViewController = controller
        popover.contentSize = content.frame.size
        self.popover = popover
        popover.show(relativeTo: bounds, of: self, preferredEdge: .maxY)
        installMonitor()
        setSelection(rows.firstIndex { !$0.isHidden } ?? 0)
    }

    func closePanel() {
        removeMonitor()
        let closing = popover
        popover = nil
        rows = []
        search = nil
        closing?.performClose(nil)
    }

    func popoverDidClose(_ notification: Notification) { removeMonitor() }

    private func rebuildOpenPanel() {
        guard panelIsOpen, let popover else { return }
        let content = makeContent()
        popover.contentViewController?.view = content
        popover.contentSize = content.frame.size
        setSelection(rows.firstIndex { !$0.isHidden } ?? 0)
    }

    private func refreshOpenRows() {
        for row in rows {
            guard let item = items.first(where: { $0.id == row.itemID }) else { continue }
            row.apply(
                item: item, image: glyph(item, 18), chrome: chrome(item.id), shortcut: shortcut(item.id))
        }
    }

    private func makeContent() -> NSView {
        let font = NSFont.systemFont(ofSize: 13)
        let shortcutFont = NSFont.systemFont(ofSize: 11)
        let widest =
            items.map { ($0.name as NSString).size(withAttributes: [.font: font]).width }.max() ?? 140
        let shortcutExtra =
            items.map { shortcut($0.id) }.map { text -> CGFloat in
                text.isEmpty ? 0 : (text as NSString).size(withAttributes: [.font: shortcutFont]).width + 12
            }.max() ?? 0
        let width = min(520, max(300, ceil(widest) + 96 + shortcutExtra))
        let showSearch = items.count > 8
        let showHint = !items.isEmpty && !items.contains(where: \.pinned)
        let showOverflow = hiddenPinned > 0
        let showCaption = showHint || showOverflow
        let rowHeight: CGFloat = 32
        let visibleList = CGFloat(min(max(items.count, 1), 12)) * rowHeight
        var height: CGFloat = 8
        if failure != nil { height += 40 }
        if showCaption { height += 22 }
        if showSearch { height += 30 }
        let listTop = height
        height += visibleList + 6 + 1 + rowHeight * 2 + 8
        let container = FlippedContainer(frame: NSRect(x: 0, y: 0, width: width, height: height))
        container.identifier = NSUserInterfaceItemIdentifier("ArcReplica.Extensions.Panel")
        var y: CGFloat = 8
        if let failure {
            let label = wrapping(failure, width: width - 24, color: .systemRed, size: 12)
            label.frame = NSRect(x: 12, y: y, width: width - 24, height: 36)
            container.addSubview(label)
            y += 40
        }
        if showCaption {
            let caption = showOverflow ? "窗口较窄，靠左的 \(hiddenPinned) 个固定按钮收在菜单里" : "点击右侧图钉，固定到地址栏"
            let label = NSTextField(labelWithString: caption)
            label.font = .systemFont(ofSize: 11)
            label.textColor = .secondaryLabelColor
            label.frame = NSRect(x: 12, y: y, width: width - 24, height: 16)
            container.addSubview(label)
            y += 22
        }
        if showSearch {
            let field = NSSearchField(frame: NSRect(x: 10, y: y, width: width - 20, height: 24))
            field.placeholderString = "搜索扩展"
            field.delegate = self
            field.sendsSearchStringImmediately = true
            container.addSubview(field)
            search = field
            y += 30
        }
        let document = FlippedContainer(
            frame: NSRect(x: 0, y: 0, width: width, height: CGFloat(items.count) * rowHeight))
        rows = items.map { item in
            let row = ExtensionMenuRow(frame: NSRect(x: 0, y: 0, width: width, height: rowHeight))
            row.apply(
                item: item, image: glyph(item, 18), chrome: chrome(item.id), shortcut: shortcut(item.id))
            row.onActivate = { [weak self] in self?.activate(item.id) }
            row.onTogglePin = { [weak self] in self?.actions.togglePin(item.id) }
            row.onContext = { [weak self] event in self?.presentContext(for: item.id, event: event) }
            document.addSubview(row)
            return row
        }
        layoutRows(in: document, width: width)
        let scroll = NSScrollView(frame: NSRect(x: 0, y: listTop, width: width, height: visibleList))
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = items.count > 12
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        let clip = FlippedClipView()
        clip.drawsBackground = false
        scroll.contentView = clip
        scroll.documentView = document
        container.addSubview(scroll)
        let note = NSTextField(labelWithString: items.isEmpty ? "还没有安装扩展。" : "没有匹配的扩展")
        note.font = .systemFont(ofSize: 12)
        note.textColor = .secondaryLabelColor
        note.frame = NSRect(x: 12, y: listTop + 8, width: width - 24, height: 18)
        note.isHidden = !items.isEmpty
        container.addSubview(note)
        filterNote = note
        y = listTop + visibleList + 4
        let line = NSBox(frame: NSRect(x: 10, y: y, width: width - 20, height: 1))
        line.boxType = .separator
        container.addSubview(line)
        y += 5
        container.addSubview(
            textRow("安装本地扩展…", y: y, width: width, enabled: !installing) { [weak self] in
                guard let self else { return }
                self.closePanel()
                DispatchQueue.main.async { self.actions.install() }
            })
        y += rowHeight
        container.addSubview(
            textRow("管理扩展…", y: y, width: width, enabled: true) { [weak self] in
                guard let self else { return }
                self.closePanel()
                DispatchQueue.main.async { self.actions.manage() }
            })
        return container
    }

    private func textRow(
        _ title: String, y: CGFloat, width: CGFloat, enabled: Bool, action: @escaping () -> Void
    ) -> ExtensionMenuRow {
        let row = ExtensionMenuRow(frame: NSRect(x: 4, y: y, width: width - 8, height: 32))
        row.apply(title: title, enabled: enabled)
        row.onActivate = { if enabled { action() } }
        return row
    }

    private func layoutRows(in document: NSView, width: CGFloat) {
        var y: CGFloat = 0
        for row in rows where !row.isHidden {
            row.frame = NSRect(x: 4, y: y, width: width - 8, height: 32)
            y += 32
        }
        document.frame.size = NSSize(width: width, height: max(y, 1))
    }

    func controlTextDidChange(_ notification: Notification) { applyFilter() }

    private func applyFilter() {
        let query = search?.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        for row in rows {
            row.isHidden = !query.isEmpty && !row.titleText.lowercased().contains(query)
        }
        if let document = rows.first?.superview {
            layoutRows(in: document, width: document.frame.width)
        }
        let matched = rows.contains { !$0.isHidden }
        filterNote?.isHidden = items.isEmpty ? false : matched || query.isEmpty
        if items.isEmpty { filterNote?.stringValue = "还没有安装扩展。" } else { filterNote?.stringValue = "没有匹配的扩展" }
        setSelection(rows.firstIndex { !$0.isHidden } ?? 0)
    }

    private func activate(_ id: UUID) {
        // The action popover cannot replace this panel on the same anchor in the same turn.
        closePanel()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.actions.perform(id, self)
        }
    }

    private func presentContext(for id: UUID, event: NSEvent) {
        guard let item = items.first(where: { $0.id == id }) else { return }
        let index = pinnedIDs.firstIndex(of: id)
        let menu = makeExtensionContextMenu(
            item: item, anchor: self, canMoveLeft: (index ?? 0) > 0,
            canMoveRight: index.map { $0 + 1 < pinnedIDs.count } ?? false, chrome: chrome(id),
            actions: actions,
            dismiss: { [weak self] in self?.closePanel() })
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    private func setSelection(_ index: Int) {
        selection = index
        for (offset, row) in rows.enumerated() {
            row.highlighted = offset == index && !row.isHidden
            row.refreshFill()
        }
        if rows.indices.contains(index) { rows[index].scrollToVisible(rows[index].bounds) }
    }

    private func moveSelection(_ delta: Int) {
        let visible = rows.enumerated().filter { !$0.element.isHidden }
        guard !visible.isEmpty else { return }
        let current = visible.firstIndex { $0.offset == selection } ?? (delta > 0 ? -1 : visible.count)
        let next = (current + delta + visible.count) % visible.count
        setSelection(visible[next].offset)
    }

    private func installMonitor() {
        removeMonitor()
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) {
            [weak self] event in
            guard let self else { return event }
            return self.handle(event)
        }
    }

    private func removeMonitor() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        guard panelIsOpen else {
            removeMonitor()
            return event
        }
        if event.type == .keyDown {
            let panelWindow = popover?.contentViewController?.view.window
            guard NSApp.keyWindow === panelWindow || NSApp.keyWindow === window else { return event }
            return handleKey(event)
        }
        if event.window === popover?.contentViewController?.view.window { return event }
        if event.window === window, bounds.contains(convert(event.locationInWindow, from: nil)) {
            return event
        }
        closePanel()
        return event
    }

    private func handleKey(_ event: NSEvent) -> NSEvent? {
        let editing = search?.currentEditor() != nil
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let plain = !flags.contains(.command) && !flags.contains(.option) && !flags.contains(.control)
        switch event.keyCode {
        case 53 where plain:
            if editing, search?.stringValue.isEmpty == false {
                search?.stringValue = ""
                applyFilter()
                return nil
            }
            closePanel()
            return nil
        case 126 where plain && !editing:
            moveSelection(-1)
            return nil
        case 125 where plain && !editing:
            moveSelection(1)
            return nil
        case 36 where plain, 76 where plain:
            if let row = rows.first(where: { $0.itemID != nil && !$0.isHidden && $0.highlighted })
                ?? rows.first(where: {
                    $0.itemID != nil && !$0.isHidden
                })
            {
                row.activate()
            }
            return nil
        case 49 where plain && !editing:
            if let row = rows.first(where: { $0.highlighted && !$0.isHidden }) { row.togglePin() }
            return nil
        default:
            return event
        }
    }
}

private final class ExtensionMenuCommand: NSMenuItem {
    private let perform: () -> Void

    init(_ title: String, enabled: Bool = true, perform: @escaping () -> Void) {
        self.perform = perform
        super.init(title: title, action: nil, keyEquivalent: "")
        target = self
        action = #selector(invoke)
        isEnabled = enabled
    }

    required init(coder: NSCoder) { fatalError("Extension menu commands are created in code") }
    @objc private func invoke() { perform() }
}

@MainActor
private func extensionPinLabel(_ pinned: Bool, configuration: NSImage.SymbolConfiguration? = nil) -> MenuCommandLabel {
    MenuCommandLabel(
        isOn: pinned, off: ("固定到地址栏", BrowserSymbol.pin.rawValue), on: ("取消固定", "pin.fill"),
        configuration: configuration)
}

@available(macOS 15.4, *)
@MainActor
private func makeExtensionContextMenu(
    item: WebExtensionHost.Item, anchor: NSView, canMoveLeft: Bool, canMoveRight: Bool,
    chrome: WebExtensionActionChrome, actions: WebExtensionMenuActions, dismiss: @escaping () -> Void
) -> NSMenu {
    func afterClosing(_ action: @escaping () -> Void) {
        dismiss()
        DispatchQueue.main.async { action() }
    }
    let menu = NSMenu()
    menu.autoenablesItems = false
    menu.addItem(withTitle: item.name, action: nil, keyEquivalent: "").isEnabled = false
    let label = extensionPinLabel(item.pinned)
    let pin = ExtensionMenuCommand(label.title) { actions.togglePin(item.id) }
    pin.image = label.image
    menu.addItem(pin)
    if item.pinned {
        menu.addItem(ExtensionMenuCommand("向左移动", enabled: canMoveLeft) { actions.move(item.id, false) })
        menu.addItem(ExtensionMenuCommand("向右移动", enabled: canMoveRight) { actions.move(item.id, true) })
    }
    let contributions = actions.contributions(item.id)
    append(contributions.action, to: menu)
    append(contributions.commands, to: menu)
    if chrome.hasOptions {
        if menu.items.last?.isSeparatorItem != true { menu.addItem(.separator()) }
        menu.addItem(ExtensionMenuCommand("选项…") { afterClosing { actions.options(item.id, anchor) } })
    }
    if menu.items.last?.isSeparatorItem != true { menu.addItem(.separator()) }
    menu.addItem(ExtensionMenuCommand("管理扩展…") { afterClosing(actions.manage) })
    menu.addItem(ExtensionMenuCommand("移除…") { afterClosing { actions.remove(item.id) } })
    return menu
}

@available(macOS 15.4, *)
private func append(_ items: [NSMenuItem], to menu: NSMenu) {
    guard !items.isEmpty else { return }
    if !menu.items.isEmpty { menu.addItem(.separator()) }
    items.forEach(menu.addItem)
}

private func wrapping(_ text: String, width: CGFloat, color: NSColor, size: CGFloat) -> NSTextField {
    let label = NSTextField(wrappingLabelWithString: text)
    label.font = .systemFont(ofSize: size)
    label.textColor = color
    label.preferredMaxLayoutWidth = width
    return label
}

private final class FlippedContainer: NSView {
    override var isFlipped: Bool { true }
}

private final class FlippedClipView: NSClipView {
    override var isFlipped: Bool { true }
}

private final class ExtensionBadgeView: NSView {
    var text = "" {
        didSet {
            isHidden = text.isEmpty
            invalidateIntrinsicContentSize()
            needsDisplay = true
        }
    }

    override var intrinsicContentSize: NSSize {
        guard !text.isEmpty else { return NSSize(width: 0, height: 0) }
        let font = NSFont.systemFont(ofSize: 9, weight: .bold)
        let width = min(28, (text as NSString).size(withAttributes: [.font: font]).width + 8)
        return NSSize(width: max(14, width), height: 13)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard !text.isEmpty else { return }
        NSColor.systemRed.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
        let font = NSFont.systemFont(ofSize: 9, weight: .bold)
        let string = NSAttributedString(
            string: text, attributes: [.font: font, .foregroundColor: NSColor.white])
        let size = string.size()
        string.draw(
            at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2 - 0.5))
    }
}

@available(macOS 15.4, *)
private final class ExtensionMenuRow: ExtensionHoverControl {
    var itemID: UUID?
    var titleText = ""
    private var showsIcon: Bool { itemID != nil }
    var onActivate: () -> Void = {}
    var onTogglePin: () -> Void = {}
    var onContext: (NSEvent) -> Void = { _ in }
    private let icon = NSImageView()
    private let title = NSTextField(labelWithString: "")
    private let shortcut = NSTextField(labelWithString: "")
    private let badge = ExtensionBadgeView()
    private let pin = ForwardingButton()
    private var actionEnabled = true

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        icon.imageScaling = .scaleProportionallyUpOrDown
        title.font = .systemFont(ofSize: 13)
        title.lineBreakMode = .byTruncatingTail
        title.maximumNumberOfLines = 1
        title.cell?.truncatesLastVisibleLine = true
        shortcut.font = .systemFont(ofSize: 11)
        shortcut.textColor = .secondaryLabelColor
        shortcut.isHidden = true
        pin.isBordered = false
        pin.imagePosition = .imageOnly
        pin.imageScaling = .scaleProportionallyDown
        pin.target = self
        pin.action = #selector(togglePin)
        pin.refusesFirstResponder = true
        pin.owner = self
        addSubview(icon)
        addSubview(title)
        addSubview(shortcut)
        addSubview(badge)
        addSubview(pin)
    }

    required init?(coder: NSCoder) { nil }

    func apply(
        item: WebExtensionHost.Item, image: NSImage, chrome: WebExtensionActionChrome,
        shortcut shortcutText: String
    ) {
        itemID = item.id
        titleText = item.name
        actionEnabled = chrome.enabled
        icon.image = image
        icon.identifier = NSUserInterfaceItemIdentifier("ArcReplica.Extensions.MenuIcon.\(item.name)")
        icon.isHidden = false
        pin.isHidden = false
        title.stringValue = item.name
        title.textColor = chrome.enabled ? .labelColor : .tertiaryLabelColor
        shortcut.stringValue = shortcutText
        shortcut.isHidden = shortcutText.isEmpty
        badge.text = chrome.badge
        let label = extensionPinLabel(item.pinned, configuration: .init(pointSize: 12, weight: .semibold))
        let help = item.pinned ? "从地址栏取消固定" : label.title
        pin.image = label.image
        pin.toolTip = help
        pin.setAccessibilityLabel(help + " " + item.name)
        toolTip = chrome.enabled ? nil : "此扩展在当前网页不可用"
        needsLayout = true
        refreshFill()
    }

    func apply(title text: String, enabled: Bool) {
        itemID = nil
        titleText = text
        icon.isHidden = true
        pin.isHidden = true
        shortcut.stringValue = ""
        shortcut.isHidden = true
        badge.text = ""
        title.stringValue = text
        title.textColor = enabled ? .labelColor : .tertiaryLabelColor
        actionEnabled = enabled
        needsLayout = true
    }

    func activate() { onActivate() }
    @objc func togglePin() { onTogglePin() }

    override func layout() {
        super.layout()
        let height = bounds.height
        icon.frame = NSRect(x: 8, y: (height - 18) / 2, width: 18, height: 18)
        icon.isHidden = !showsIcon
        pin.frame = NSRect(x: bounds.width - 30, y: (height - 22) / 2, width: 22, height: 22)
        pin.isHidden = !showsIcon
        let badgeSize = badge.intrinsicContentSize
        let pinLeft = showsIcon ? pin.frame.minX : bounds.width - 8
        if badge.isHidden || badgeSize.width == 0 {
            badge.frame = .zero
        } else {
            badge.frame = NSRect(
                x: pinLeft - badgeSize.width - 4, y: (height - badgeSize.height) / 2, width: badgeSize.width,
                height: badgeSize.height)
        }
        let titleX: CGFloat = showsIcon ? 34 : 12
        var titleRight = (badge.isHidden ? pinLeft : badge.frame.minX) - 6
        let shortcutWidth = shortcut.isHidden ? 0 : shortcut.intrinsicContentSize.width
        if shortcutWidth > 0 {
            let shortcutX = titleRight - shortcutWidth
            shortcut.frame = NSRect(x: shortcutX, y: (height - 16) / 2, width: shortcutWidth, height: 16)
            titleRight = shortcutX - 8
        } else {
            shortcut.frame = .zero
        }
        title.frame = NSRect(x: titleX, y: (height - 18) / 2, width: max(12, titleRight - titleX), height: 18)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        guard bounds.contains(local) else { return nil }
        if showsIcon, pin.frame.contains(local) { return pin }
        return self
    }

    override func mouseDown(with event: NSEvent) { refreshFill(pressed: true) }
    override func mouseUp(with event: NSEvent) {
        refreshFill()
        guard actionEnabled || !showsIcon, bounds.contains(convert(event.locationInWindow, from: nil)) else {
            return
        }
        // Disabled actions still accept the click so the toolbar and menu behave the same:
        // the runtime no-ops, and the tooltip explains why.
        if showsIcon, !actionEnabled { return }
        onActivate()
    }
    override func rightMouseDown(with event: NSEvent) {
        guard itemID != nil else { return }
        onContext(event)
    }

    override var highlightColor: NSColor { .labelColor }
}

@available(macOS 15.4, *)
private final class ForwardingButton: NSButton {
    weak var owner: ExtensionMenuRow?
    override func rightMouseDown(with event: NSEvent) { owner?.rightMouseDown(with: event) }
}

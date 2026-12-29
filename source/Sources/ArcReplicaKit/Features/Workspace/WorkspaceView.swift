import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct WorkspaceView: View {
    @ObservedObject var store: BrowserStore
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var sidebarWidth: CGFloat = ReplicaTheme.sidebarDefault
    @State private var sidebarDragging = false
    @State private var sidebarHoverExpanded = false
    @State private var sidebarHoverTask: Task<Void, Never>?
    @State private var windowWidth: CGFloat = 0
    var body: some View {
        ZStack {
            nativeBackground
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    if store.state.sidebarVisible {
                        HStack(spacing: 0) {
                            SidebarView(store: store, compact: sidebarIsCompact).equatable()
                                .frame(width: sidebarWidth).frame(maxHeight: .infinity)
                            sidebarDivider
                        }
                        .frame(maxHeight: .infinity)
                        .background(SidebarHoverTracker(onChange: updateSidebarHover))
                    }
                    VStack(spacing: 0) {
                        BrowserToolbar(store: store)
                            .frame(minHeight: ReplicaTheme.toolbarRowMinimum)
                            .padding(.top, ReplicaTheme.toolbarTopInset)
                            .padding(.bottom, ReplicaTheme.toolbarBottomGap)
                        content.clipShape(RoundedRectangle(cornerRadius: ReplicaTheme.pageCornerRadius))
                            .overlay(
                                RoundedRectangle(cornerRadius: ReplicaTheme.pageCornerRadius).stroke(
                                    Line.hairline, lineWidth: 1)
                            )
                            // The page floats over the tinted chrome. The shadow belongs to a plain
                            // shape behind it, so the web view layer is never rasterised for it.
                            .background {
                                RoundedRectangle(cornerRadius: ReplicaTheme.pageCornerRadius, style: .continuous)
                                    .fill(.white)
                                    .shadow(DropShadow.card)
                                    .accessibilityHidden(true)
                            }
                            .overlayPreferenceValue(FindPaneBounds.self) { panes in
                                if store.showFind, let id = store.selectedTab?.id {
                                    GeometryReader { geometry in
                                        FindBar(store: store, pane: panes[id].map { geometry[$0] })
                                    }
                                }
                            }
                            .padding(.trailing, 10)
                    }.frame(minWidth: ReplicaTheme.contentMinimumWidth)
                }
                SpaceBar(store: store)
            }
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: { width in
                windowWidth = width
                guard !sidebarDragging else { return }
                syncSidebarWidth(in: width, animated: false)
            }
            if let recording = store.websiteRecording {
                VStack {
                    HStack(spacing: 12) {
                        Image(systemName: "record.circle.fill").foregroundStyle(.red)
                        Text("正在录制此页 · 最长 5 分钟").fontWeight(.medium)
                        Button("取消") { Task { await store.finishWebsiteRecording(keep: false) } }
                        Button("停止并检查") { Task { await store.finishWebsiteRecording(keep: true) } }
                            .buttonStyle(.borderedProminent)
                    }.padding(10).background(.regularMaterial, in: Capsule()).shadow(radius: 5)
                    Spacer()
                }.padding(.top, 56)
                .onChange(of: store.selectedTab?.id) { _, id in
                    if id != recording.page.id { store.cancelWebsiteRecording(on: recording.page) }
                }
            }
            if let request = store.pageQR {
                ZStack {
                    Color.clear.contentShape(Rectangle()).onTapGesture { store.pageQR = nil }
                        .accessibilityHidden(true)
                    PageQRCard(request: request) { store.pageQR = nil }
                        .padding(.top, ReplicaTheme.popoverBelowToolbar).padding(.trailing, 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            if let mode = store.palette {
                Fill.scrim.ignoresSafeArea().onTapGesture { store.palette = nil }
                VStack {
                    CommandPalette(store: store, mode: mode).id(mode).padding(.top, 115)
                    Spacer()
                }
            }
            if let request = store.peek { PeekOverlay(store: store, request: request).id(request.id) }
            if let summary = store.pageSummary {
                PageSummaryCard(summary: summary) { store.pageSummary = nil }
            }
            if let annotation = store.annotation {
                SnapshotAnnotator(store: store, annotation: annotation)
            }
            if let volumeID = store.volumeTabID, let tab = store.tab(volumeID) {
                TabVolumeCard(store: store, tab: tab)
            }
            if store.miniPlayerVisible {
                MiniPlayerBar(store: store).padding(.bottom, SpaceBar.height)
            }
            if store.trayVisible { AppTrayBar(store: store) }
            if let previewID = store.sidebarPreviewTabID, let tab = store.tab(previewID),
                !store.contentAlreadyShows(previewID)
            {
                SidebarPreviewCard(
                    store: store, tab: tab,
                    leading: sidebarWidth + ReplicaTheme.paneDividerThickness + 24)
            }
            // The first takeover can copy hundreds of megabytes; without this bar it looks hung.
            // Screen readers get the stage from the label rather than the bar's percentage.
            if let stage = store.offlineImportStage {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(ArcOfflineImport.title(stage))
                    }
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.bottom, SpaceBar.height + 22)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .ignoresSafeArea()
        .onAppear { syncSidebarWidth(in: windowWidth, animated: false) }
        .onDisappear { sidebarHoverTask?.cancel() }
        .onReceive(store.sidebarTabActivated) { _ in
            // The tracker stays inside until a real exit, so the next move cannot reopen the strip.
            sidebarHoverTask?.cancel()
            applySidebarHover(false)
        }
        .onChange(of: store.state.sidebarWidth) { _, _ in
            guard !sidebarDragging else { return }
            syncSidebarWidth(in: windowWidth, animated: false)
        }
        .onChange(of: store.typeTravelQuery) { _, _ in
            syncSidebarWidth(in: windowWidth, animated: true)
        }
        .onChange(of: voiceOverEnabled) { _, _ in
            syncSidebarWidth(in: windowWidth, animated: true)
        }
        .sheet(item: $store.library) { page in
            LibraryView(store: store, page: page).frame(width: 860, height: 590).dialogMovable()
        }
        .sheet(item: $store.websiteAutomation) { target in
            WebsiteAutomationEditor(store: store, target: target).dialogMovable()
        }
        .sheet(item: $store.tools) { tools in
            BrowserToolsView(tools: tools).dialogMovable()
        }
        .sheet(item: $store.cookieEditor) { target in
            CookieEditor(store: store, target: target).dialogMovable()
        }
        .sheet(item: $store.iconPicker) { request in
            SidebarIconPicker(
                store: store, title: "更改图标", subtitle: request.title, current: request.current,
                defaultTarget: request.id
            ) { icon in
                store.change { $0.setIcon(icon, for: request.id) }
            }.dialogMovable()
        }
        .alert(
            AppIdentity.current.displayName,
            isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })
        ) {
            Button("好") { store.message = nil }
        } message: {
            Text(store.message ?? "")
        }
    }
    private var sidebarDivider: some View {
        PaneDivider(
            axis: .horizontal,
            identifier: InterfaceID.sidebarResize,
            label: "调整侧栏宽度",
            hint: "拖拽调整宽度，双击恢复默认",
            onBegin: {
                sidebarDragging = true
                sidebarHoverTask?.cancel()
                sidebarHoverTask = nil
                sidebarHoverExpanded = true
                let preferred = preferredSidebarWidth(in: windowWidth)
                sidebarWidth = preferred
                return preferred
            },
            onChange: { origin, growth, width in
                sidebarWidth = ReplicaTheme.clampedSidebarWidth(origin + growth, windowWidth: width)
            },
            onEnd: { origin, growth, width in
                guard growth != 0 else {
                    sidebarDragging = false
                    return
                }
                let resolved = ReplicaTheme.clampedSidebarWidth(origin + growth, windowWidth: width)
                sidebarWidth = resolved
                store.change { $0.sidebarWidth = Double(resolved) }
                sidebarDragging = false
                reevaluateSidebarHover()
            },
            onReset: { width in
                sidebarDragging = false
                let resolved = ReplicaTheme.clampedSidebarWidth(
                    ReplicaTheme.sidebarDefault, windowWidth: width)
                sidebarWidth = resolved
                store.change { $0.sidebarWidth = Double(resolved) }
                reevaluateSidebarHover()
            }
        )
        .frame(width: ReplicaTheme.paneDividerThickness)
        .frame(maxHeight: .infinity)
    }

    /// The condensed presentation follows the width actually available, not the collapse ratio:
    /// half of a very wide preference can still be wide enough for the regular layout.
    private var sidebarIsCompact: Bool {
        sidebarWidth < ReplicaTheme.sidebarCompactLayoutWidth
    }

    /// Preferred width, clamped for the current window. A temporary narrow window does not
    /// overwrite the saved preference; the next wide layout reads `sidebarWidth` again.
    private func preferredSidebarWidth(in width: CGFloat) -> CGFloat {
        ReplicaTheme.clampedSidebarWidth(
            CGFloat(store.state.sidebarWidth ?? Double(ReplicaTheme.sidebarDefault)), windowWidth: width)
    }

    /// The sidebar rests at half its preferred width. Hovering expands it again without touching
    /// the saved preference; manual resizing remains the only writer of `state.sidebarWidth`.
    private func targetSidebarWidth(in width: CGFloat) -> CGFloat {
        let preferred = preferredSidebarWidth(in: width)
        let keyboardInteracting = !store.typeTravelQuery.isEmpty
        guard !sidebarHoverExpanded && !sidebarDragging && !keyboardInteracting && !voiceOverEnabled
        else { return preferred }
        return preferred / 2
    }

    private func syncSidebarWidth(in width: CGFloat, animated: Bool) {
        let target = targetSidebarWidth(in: width)
        guard abs(sidebarWidth - target) > 0.5 else { return }
        if animated {
            withMotion(Motion.standard) { sidebarWidth = target }
        } else {
            sidebarWidth = target
        }
    }

    private func applySidebarHover(_ expanded: Bool) {
        sidebarHoverTask = nil
        sidebarHoverExpanded = expanded
        syncSidebarWidth(in: windowWidth, animated: true)
    }

    /// Crossing back before the delay expires cancels the transition in either direction.
    /// Only collapse waits for a drag or menu interaction to finish.
    private func updateSidebarHover(_ inside: Bool) {
        sidebarHoverTask?.cancel()
        sidebarHoverTask = nil
        guard inside != sidebarHoverExpanded else { return }
        sidebarHoverTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(inside ? 600 : 180))
            while !inside && !Task.isCancelled
                && (sidebarDragging || store.menuTrackingCount > 0 || NSEvent.pressedMouseButtons != 0)
            {
                try? await Task.sleep(for: .milliseconds(80))
            }
            guard !Task.isCancelled else { return }
            applySidebarHover(inside)
        }
    }

    /// A resize can move the gutter out from under a stationary pointer. The tracking area does
    /// not always get a fresh enter/exit pair for that geometry change, so use the mouse-up event.
    private func reevaluateSidebarHover() {
        guard let event = NSApp.currentEvent, let window = event.window,
            let content = window.contentView
        else { return }
        let point = event.locationInWindow
        let width = sidebarWidth + ReplicaTheme.paneDividerThickness
        updateSidebarHover(
            point.x >= 0 && point.x <= width && point.y >= SpaceBar.height
                && point.y <= content.bounds.height)
    }

    @ViewBuilder var content: some View {
        if store.isDisposed {
            Color.clear
        } else if let group = store.state.activeSplitGroup {
            NativeSplitGroupView(store: store, groupID: group.id)
        } else if let tab = store.selectedTab {
            if let secondary = store.secondaryTab {
                let secondaryLeads = secondary.id == store.splitLeadingTabID
                let leading = secondaryLeads ? secondary : tab
                let trailing = secondaryLeads ? tab : secondary
                if store.state.splitVertical {
                    HSplitView {
                        pane(leading).frame(minWidth: 220)
                        pane(trailing).frame(minWidth: 220)
                    }
                } else {
                    VSplitView {
                        pane(leading).frame(minHeight: 160)
                        pane(trailing).frame(minHeight: 160)
                    }
                }
            } else {
                BrowserPane(controller: store.controller(tab))
            }
        } else {
            StartPage(store: store)
        }
    }
    var nativeBackground: Color {
        let c = SpaceThemeColor.backgroundColor(in: store.state.currentSpace.arcTheme)
        if let r = c?["red"].double, let g = c?["green"].double, let b = c?["blue"].double {
            return Color(red: r, green: g, blue: b, opacity: c?["alpha"].double ?? 1)
        }
        return Color(hex: store.state.currentSpace.color)
    }
    func pane(_ tab: BrowserTab) -> some View {
        let style = store.state.tabStyle(for: tab)
        return VStack(spacing: 0) {
            HStack {
                style?.prefixIcon(size: 14)
                Text(tab.title).lineLimit(1).font(.system(size: 11, weight: .medium))
                Spacer()
                Button {
                    store.select(tab.id)
                } label: {
                    Image(symbol: .focus)
                }.help("设为主标签")
                Button {
                    store.change { $0.secondaryTabID = nil }
                } label: {
                    Image(symbol: .singlePane)
                }.help("结束分屏")
            }.buttonStyle(.plain).padding(9).foregroundStyle(style?.foregroundColor ?? .primary)
                .background(style?.backgroundColor ?? Surface.selected)
            BrowserPane(controller: store.controller(tab)).id(tab.id.uuidString + tab.profileID.uuidString)
        }
    }
}

/// Geometric hover state for the whole strip, including the resize gutter. SwiftUI's parent-level
/// `onHover` is unreliable once every row is hit-testable; synthesized events are deliberately not
/// trusted for a different location, because tracking areas also consult the live cursor.
private struct SidebarHoverTracker: NSViewRepresentable {
    var onChange: (Bool) -> Void

    func makeNSView(context: Context) -> SidebarHoverTrackerView {
        let view = SidebarHoverTrackerView()
        view.onChange = onChange
        return view
    }

    func updateNSView(_ view: SidebarHoverTrackerView, context: Context) {
        view.onChange = onChange
    }
}

private final class SidebarHoverTrackerView: NSView {
    var onChange: (Bool) -> Void = { _ in }
    private var hovering = false
    private var monitor: Any?

    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            note(false)
            return
        }
        if monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(
                matching: [
                    .mouseMoved, .mouseEntered, .mouseExited, .leftMouseDown, .leftMouseUp,
                    .leftMouseDragged, .rightMouseDown, .rightMouseUp, .rightMouseDragged,
                    .otherMouseDown, .otherMouseUp, .otherMouseDragged, .scrollWheel,
                ]
            ) { [weak self] event in
                guard let self else { return event }
                self.noteLivePointerLocation()
                return event
            }
        }
        DispatchQueue.main.async { [weak self] in
            self?.noteLivePointerLocation()
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        addTrackingArea(
            NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self))
    }

    override func mouseEntered(with event: NSEvent) { noteLivePointerLocation() }
    override func mouseExited(with event: NSEvent) { noteLivePointerLocation() }

    private func noteLivePointerLocation() {
        guard let window else { return }
        note(bounds.contains(convert(window.mouseLocationOutsideOfEventStream, from: nil)))
    }

    private func note(_ inside: Bool) {
        guard inside != hovering else { return }
        hovering = inside
        onChange(inside)
    }

    deinit {
        if let monitor { NSEvent.removeMonitor(monitor) }
    }
}

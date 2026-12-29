import AppKit
import SwiftUI

/// Gutter between two panes. `growth` is positive when the leading pane should grow:
/// to the right on a vertical bar, and downward on a horizontal bar. The distance is
/// measured from the mouse-down point in window coordinates, so the bar moving under
/// the pointer does not compound the drag.
struct PaneDivider: NSViewRepresentable {
    enum Axis: Equatable { case horizontal, vertical }

    var axis: Axis
    var identifier: String
    var label: String
    var hint: String
    var onBegin: () -> CGFloat
    var onChange: (_ origin: CGFloat, _ growth: CGFloat, _ windowWidth: CGFloat) -> Void
    var onEnd: (_ origin: CGFloat, _ growth: CGFloat, _ windowWidth: CGFloat) -> Void
    var onReset: (_ windowWidth: CGFloat) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> PaneDividerView {
        let view = PaneDividerView()
        view.coordinator = context.coordinator
        apply(view, context: context)
        return view
    }

    func updateNSView(_ view: PaneDividerView, context: Context) {
        view.coordinator = context.coordinator
        apply(view, context: context)
    }

    private func apply(_ view: PaneDividerView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onBegin = onBegin
        coordinator.onChange = onChange
        coordinator.onEnd = onEnd
        coordinator.onReset = onReset
        if view.axis != axis {
            view.axis = axis
            view.window?.invalidateCursorRects(for: view)
        }
        view.toolTip = hint
        view.setAccessibilityElement(true)
        view.setAccessibilityRole(.splitter)
        view.setAccessibilityIdentifier(identifier)
        view.setAccessibilityLabel(label)
        view.setAccessibilityHelp(hint)
    }

    final class Coordinator {
        /// Value returned by `onBegin`, such as the sidebar width or an unused placeholder.
        var origin: CGFloat = 0
        var onBegin: () -> CGFloat = { 0 }
        var onChange: (CGFloat, CGFloat, CGFloat) -> Void = { _, _, _ in }
        var onEnd: (CGFloat, CGFloat, CGFloat) -> Void = { _, _, _ in }
        var onReset: (CGFloat) -> Void = { _ in }
    }
}

final class PaneDividerView: NSView {
    var axis: PaneDivider.Axis = .horizontal
    var coordinator: PaneDivider.Coordinator?
    private var tracking = false
    private var hover = false
    /// Pointer position in window coordinates at mouse-down.
    private var originPoint: CGFloat = 0
    private var lastGrowth: CGFloat = 0

    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        discardCursorRects()
        addCursorRect(bounds, cursor: axis == .horizontal ? .resizeLeftRight : .resizeUpDown)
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

    override func mouseEntered(with event: NSEvent) {
        hover = true
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        hover = false
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount >= 2 {
            tracking = false
            lastGrowth = 0
            coordinator?.onReset(windowWidth)
            needsDisplay = true
            return
        }
        originPoint = axisValue(of: event)
        coordinator?.origin = coordinator?.onBegin() ?? 0
        lastGrowth = 0
        tracking = true
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard tracking, let coordinator else { return }
        lastGrowth = growth(of: event)
        coordinator.onChange(coordinator.origin, lastGrowth, windowWidth)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard tracking, let coordinator else { return }
        tracking = false
        lastGrowth = growth(of: event)
        let origin = coordinator.origin
        let growth = lastGrowth
        lastGrowth = 0
        needsDisplay = true
        coordinator.onEnd(origin, growth, windowWidth)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window == nil, tracking, let coordinator else { return }
        tracking = false
        let origin = coordinator.origin
        let growth = lastGrowth
        lastGrowth = 0
        coordinator.onEnd(origin, growth, 0)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard hover || tracking else { return }
        NSColor.black.withAlphaComponent(tracking ? 0.35 : 0.22).setFill()
        let thickness: CGFloat = 2
        let line: NSRect
        if axis == .horizontal {
            line = NSRect(
                x: (bounds.width - thickness) / 2, y: 10, width: thickness,
                height: max(0, bounds.height - 20))
        } else {
            line = NSRect(
                x: 10, y: (bounds.height - thickness) / 2, width: max(0, bounds.width - 20),
                height: thickness)
        }
        NSBezierPath(roundedRect: line, xRadius: 1, yRadius: 1).fill()
    }

    private func growth(of event: NSEvent) -> CGFloat {
        let current = axisValue(of: event)
        return axis == .horizontal ? current - originPoint : originPoint - current
    }

    private func axisValue(of event: NSEvent) -> CGFloat {
        axis == .horizontal ? event.locationInWindow.x : event.locationInWindow.y
    }

    private var windowWidth: CGFloat { window?.contentView?.bounds.width ?? 0 }
}

import SwiftUI

/// 让以 sheet / popover 呈现的对话框支持拖动位置。
///
/// 原理:macOS 上 sheet 是一个独立的无标题栏子窗口,默认不可移动。
/// 这里在视图出现后找到所属 `NSWindow`(含父窗口),开启
/// `isMovableByWindowBackground`,从而可以在对话框背景区域按住拖动;
/// 同时叠加一个顶部把手区域,按住把手任意位置都能拖动。
struct DialogMovableModifier: ViewModifier {
    @State private var window: NSWindow?

    func body(content: Content) -> some View {
        content
            .background(
                WindowFinder { win in
                    guard let win, win !== window else { return }
                    window = win
                    applyMovable(to: win)
                }
                .frame(width: 0, height: 0)
            )
            .overlay(alignment: .top) {
                // 顶部拖拽把手:覆盖标题行一带,透明但接收鼠标按下以移动窗口。
                DialogDragHandle(targetWindow: window)
                    .frame(height: 24)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
    }

    private func applyMovable(to win: NSWindow) {
        win.isMovable = true
        win.isMovableByWindowBackground = true
        // sheet 的宿主窗口是父窗口的子窗口,父窗口同样开启以便整体跟随移动。
        win.parent?.isMovable = true
        win.parent?.isMovableByWindowBackground = true
    }
}

/// 捕获视图所在的 NSWindow。
private struct WindowFinder: NSViewRepresentable {
    let callback: (NSWindow?) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { [weak view] in
            callback(view?.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { [weak nsView] in
            callback(nsView?.window)
        }
    }
}

/// 透明的拖拽把手:按下即把拖动事件交给窗口系统处理。
private struct DialogDragHandle: NSViewRepresentable {
    let targetWindow: NSWindow?

    func makeNSView(context: Context) -> NSView {
        let view = HandleView()
        view.targetWindow = targetWindow
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        (view as? HandleView)?.targetWindow = targetWindow
    }

    private final class HandleView: NSView {
        var targetWindow: NSWindow?

        override func mouseDown(with event: NSEvent) {
            (targetWindow ?? window)?.performDrag(with: event)
        }

        override func mouseDragged(with event: NSEvent) {
            (targetWindow ?? window)?.performDrag(with: event)
        }

        // 把手自身不参与命中以外的绘制。
        override func draw(_ dirtyRect: NSRect) {}
        override var isOpaque: Bool { false }
    }
}

extension View {
    /// 为对话框( sheet / popover 内容)启用拖动移动位置。
    func dialogMovable() -> some View {
        modifier(DialogMovableModifier())
    }
}

import AppKit
import ArcReplicaDesign
import SwiftUI

struct WebSurface: NSViewRepresentable {
    let controller: BrowserSession
    func makeNSView(context: Context) -> NSView {
        controller is WebController ? WebPageHost() : controller.renderView
    }
    func updateNSView(_ host: NSView, context: Context) {
        if let host = host as? WebPageHost {
            host.display(controller)
        } else {
            // ArcCore attaches its pane to this exact view and owns its window lifecycle.
            DispatchQueue.main.async { [weak host] in host?.needsLayout = true }
        }
    }
}

final class WebPageHost: PageSurfaceView {
    func display(_ controller: BrowserSession) {
        let page = controller.renderView
        let alreadyHosted = page.superview === self
        // Already in this host is not the same as visible. A parked preload or a
        // web view hidden while it was off-screen stays blank if we return here.
        (page as? PageSurfaceView)?.endBackgroundLoad()
        page.autoresizingMask = [.width, .height]
        // The page being replaced paints over the new one even when it is earlier
        // in the subview list. Park it on the content view, outside the window,
        // and leave it parented. Detaching it lets WebKit kill the process.
        let replaced = !alreadyHosted && subviews.contains { $0 !== page }
        // Snapshot first. Parking moves the view, which mutates `subviews`.
        let departing = subviews.filter { $0 !== page }
        for other in departing {
            (other as? PageSurfaceView)?.beginBackgroundLoad()
            parkInWindow(other)
        }
        if page.superview !== self { addSubview(page) }
        if bounds.width > 0, bounds.height > 0 {
            if page.frame != bounds { page.frame = bounds }
        } else {
            needsLayout = true
        }
        concealPagesLeftUnder(page)
        (controller as? WebController)?.notePagePresented()
        guard !alreadyHosted else { return }
        if replaced, let store = controller.store, store.cachedActiveController === controller,
            !KeyboardFocus.nativeField(window?.firstResponder)
        {
            store.focusMountedPage(controller.id)
        } else {
            DispatchQueue.main.async { [weak controller, weak self] in
                guard let controller, let self, controller.renderView.superview === self else { return }
                controller.restorePageFocus()
            }
        }
    }

    /// A view that leaves the window is no longer visible to WebKit. The process
    /// becomes inactive and is killed; selecting that tab later loads it again.
    /// Keep the parked page parented, outside the visible rect.
    private func parkInWindow(_ view: NSView) {
        guard let content = window?.contentView, view !== content else {
            view.removeFromSuperview()
            return
        }
        if view.superview !== content {
            content.addSubview(view, positioned: .below, relativeTo: nil)
        }
    }

    /// Preloads are added under the window content view. Sibling order does not
    /// keep their layers underneath the page, and a later layout can move a parked
    /// frame back into the content area. Re-apply the off-screen rect for every
    /// such page, not only the one that was on top.
    private func concealPagesLeftUnder(_ page: NSView) {
        guard let content = window?.contentView else { return }
        for view in content.subviews {
            guard let surface = view as? PageSurfaceView, !(surface is WebPageHost), surface !== page
            else { continue }
            surface.beginBackgroundLoad()
        }
    }
}

struct BrowserPane: View {
    @ObservedObject var controller: BrowserSession
    func retry() { controller.reload() }

    var body: some View {
        ZStack(alignment: .top) {
            // The host must take the whole column. After a tab switch its ideal
            // height can collapse to the web view's old layer, and the theme
            // color below that strip is the mask over the rest of the page.
            WebSurface(controller: controller)
                .id(controller is WebController ? nil : ObjectIdentifier(controller))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let failure = controller.failure {
                VStack(spacing: 18) {
                    Image(symbol: .networkUnavailable).font(.system(size: 34)).foregroundStyle(.secondary)
                    Text("暂时无法打开此页面").font(.title2)
                    Text(failure).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(
                        maxWidth: 400)
                    Button("重新载入", action: retry).buttonStyle(.borderedProminent)
                        .accessibilityIdentifier(InterfaceID.retryPage)
                }.frame(maxWidth: .infinity, maxHeight: .infinity).background(.regularMaterial)
            }
            if controller.loading {
                ProgressView(value: controller.progress).progressViewStyle(.linear).tint(Color.accentColor)
                    .frame(height: 3)
            }
            if let page = controller as? WebController, let store = page.store {
                PageCredentialPrompts(store: store, page: page)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .anchorPreference(key: FindPaneBounds.self, value: .bounds) { [controller.id: $0] }
    }
}

private struct PageCredentialPrompts: View {
    @ObservedObject var store: BrowserStore
    let page: WebController

    var body: some View {
        if let request = store.credentialPicker, request.target.page === page {
            CredentialPickerOverlay(store: store, request: request).id(request.id)
        } else if let pending = store.pendingCredentialSaves[page.id],
            pending.profileID == page.profileID
        {
            CredentialSaveBar(store: store, page: page, pending: pending)
                .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
    }
}

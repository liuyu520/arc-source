import AppKit
import ArcNativeBridge
import WebKit

/// Hosts one page view. The toolbar, find bar and sidebar sit outside this view, so the
/// page rectangle is already the visible page. Two layout mistakes hide the top of a
/// document and leave it unreachable by scrolling; the same mistakes apply to the other
/// three edges.
///
/// - A non-flipped subview with only a flexible width and height stays pinned to the
///   bottom. When the surface shrinks and autoresizing misses that pass (sidebar drag,
///   split, window resize, the view leaving and re-entering the hierarchy), the page
///   view is taller than the clip and its top is cut off. Scroll offset 0 draws the
///   document top in that clipped band.
/// - The main window uses a full-size transparent titlebar. WebKit's automatic content
///   inset treats any overlap with that titlebar as obscured. A single layout pass
///   where the page view still overlaps it sticks, and scrolling cannot enter the
///   obscured band. Nothing in this browser actually covers the page view.
class PageSurfaceView: NSView {
    override var isFlipped: Bool { true }

    /// The titlebar safe area belongs to the window, not to a page that already starts
    /// below the toolbar. Passing it through makes WebKit inset the document.
    override var safeAreaInsets: NSEdgeInsets { NSEdgeInsets() }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        clipsToBounds = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        clipsToBounds = true
    }

    override func layout() {
        super.layout()
        pinHostedPages()
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        super.resizeSubviews(withOldSize: oldSize)
        pinHostedPages()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        pinHostedPages()
        onHierarchyChange?()
    }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        // Moving between the content view and the page host stays in the same window,
        // so viewDidMoveToWindow does not run. The web view would keep the old size.
        pinHostedPages()
        onHierarchyChange?()
    }

    override func viewDidEndLiveResize() {
        super.viewDidEndLiveResize()
        pinHostedPages()
    }

    /// WebKit docks its own WKWebView alongside the inspected PageWebView and sizes both.
    var dockedInspector: WKWebView? {
        guard subviews.count > 1 else { return nil }
        return subviews.first(where: { $0 is WKWebView && !($0 is PageWebView) }) as? WKWebView
    }

    private func pinHostedPages() {
        // A zero rect here is a view leaving the hierarchy or the first SwiftUI
        // pass. Applying it collapses the page; the next real layout fills it.
        let fitted = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height)
        guard fitted.width > 0, fitted.height > 0, dockedInspector == nil else { return }
        for subview in subviews {
            // A parked child must stay outside the window. Stretching it to this
            // view's bounds puts its layer back over the page being shown.
            if (subview as? PageSurfaceView)?.isParked == true { continue }
            if subview.frame != fitted { subview.frame = fitted }
            if loadsInBackground { subview.alphaValue = 0 }
            if let web = subview as? PageWebView { web.scheduleEdgeReveal() }
        }
    }

    /// The window content view is a flipped hosting view, so a non-empty frame at the
    /// origin is the top-left, on top of the favorite cards. Sibling order does not
    /// hide the page, and the out-of-process layer ignores opacity and ancestor
    /// clipping. Keep a real size, but outside the window, until the page is shown.
    ///
    /// Hosting-view layout writes `setFrameSize` and `setFrameOrigin` directly.
    /// Those do not go through the `frame` setter, so a parked page would be pulled
    /// back on screen and its layer would cover the page the user is looking at.
    private static let parkedFrame = NSRect(x: -10000, y: -10000, width: 320, height: 240)
    private var loadsInBackground = false
    private var applyingFrame = false
    var isParked: Bool { loadsInBackground }
    /// Fired when the page moves between the parked window slot and a visible host.
    /// WebKit's visibility follows that move; opacity never did.
    var onHierarchyChange: (() -> Void)?

    override var frame: NSRect {
        get { super.frame }
        set { assignFrame(newValue) }
    }

    override func setFrameSize(_ newSize: NSSize) {
        if loadsInBackground, !applyingFrame {
            assignFrame(Self.parkedFrame)
            return
        }
        super.setFrameSize(newSize)
    }

    override func setFrameOrigin(_ newOrigin: NSPoint) {
        if loadsInBackground, !applyingFrame {
            assignFrame(Self.parkedFrame)
            return
        }
        super.setFrameOrigin(newOrigin)
    }

    /// `setFrame:` calls the origin and size setters. While `applyingFrame` is set,
    /// those setters must reach NSView or the parked rect never lands.
    private func assignFrame(_ proposed: NSRect) {
        if applyingFrame { return }
        applyingFrame = true
        super.frame = loadsInBackground ? Self.parkedFrame : proposed
        applyingFrame = false
    }

    func beginBackgroundLoad() {
        loadsInBackground = true
        alphaValue = 0
        autoresizingMask = []
        frame = Self.parkedFrame
        for subview in subviews { subview.alphaValue = 0 }
    }

    func endBackgroundLoad() {
        guard loadsInBackground else { return }
        loadsInBackground = false
        alphaValue = 1
        for subview in subviews { subview.alphaValue = 1 }
    }

    override func didAddSubview(_ subview: NSView) {
        super.didAddSubview(subview)
        if loadsInBackground { subview.alphaValue = 0 }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        loadsInBackground ? nil : super.hitTest(point)
    }
}

/// WebKit turns automatic titlebar insets back on when the view moves between windows
/// or its frame changes. Clearing them after WebKit's own layout keeps all four
/// document edges reachable. Does not change the scroll offset, so a page the user
/// has scrolled stays where they left it.
/// `await web.callAsyncJavaScript` lets a suspended view raise `NSException` out of the
/// Swift task and abort the process. This calls the completion form inside an exception
/// catch, for every page, not one host.
@MainActor
func invokeWebScript(
    on web: WKWebView,
    _ functionBody: String,
    arguments: [String: Any] = [:],
    contentWorld: WKContentWorld,
    completion: @escaping (Any?) -> Void
) {
    var failure: NSString?
    let started = ARCallAsyncJavaScript(web, functionBody, arguments, contentWorld, { result, error in
        completion(error == nil ? result : nil)
    }, &failure)
    guard !started else { return }
    (web as? PageWebView)?.noteIfSuspended(failure)
    DispatchQueue.main.async { completion(nil) }
}

@MainActor
func invokeWebScript(
    on web: WKWebView,
    _ functionBody: String,
    arguments: [String: Any] = [:],
    contentWorld: WKContentWorld,
    timeout: TimeInterval = 5
) async -> Any? {
    await withCheckedContinuation { continuation in
        var resumed = false
        func finish(_ value: Any?) {
            guard !resumed else { return }
            resumed = true
            continuation.resume(returning: value)
        }
        invokeWebScript(
            on: web, functionBody, arguments: arguments, contentWorld: contentWorld
        ) { value in
            DispatchQueue.main.async { finish(value) }
        }
        // A suspended page, or a WebKit callback that never arrives, must not park the caller.
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { finish(nil) }
    }
}

class PageWebView: WKWebView {
    override func scrollWheel(with event: NSEvent) {
        if let page = navigationDelegate as? WebController, let store = page.store,
            store.showFind, store.cachedActiveController === page, event.scrollingDeltaY != 0
        {
            store.pageFind.collapse()
        }
        super.scrollWheel(with: event)
    }

    private var revealScheduled = false
    /// Runs the block once the web process is allowed to take calls.
    /// A suspended page throws on script, navigation, and snapshots.
    var whenLive: ((@escaping () -> Void) -> Void)?
    /// WebKit is still suspended after `whenLive` ran. The owner resumes again.
    var noteSuspended: (() -> Void)?

    private func live(_ body: @escaping () -> Void) {
        if let whenLive { whenLive(body) } else { body() }
    }

    /// The WebKit call itself is in Objective-C. A Swift frame under `@try` still aborts.
    func noteIfSuspended(_ failure: NSString?) {
        guard let reason = failure as String?, reason.localizedCaseInsensitiveContains("suspended") else { return }
        noteSuspended?()
    }

    override func load(_ request: URLRequest) -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebLoadRequest(self, request, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func loadHTMLString(_ string: String, baseURL: URL?) -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebLoadHTML(self, string, baseURL, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func loadFileURL(_ URL: URL, allowingReadAccessTo readAccessURL: URL) -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebLoadFile(self, URL, readAccessURL, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func reload() -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebReload(self, false, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func reloadFromOrigin() -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebReload(self, true, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func goBack() -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebGo(self, false, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func goForward() -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebGo(self, true, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    /// Titles and URLs of this page's session history. A suspended page returns an empty list.
    func sessionHistoryRows() -> [[String: String]] {
        var failure: NSString?
        let raw = ARWebSessionHistory(self, &failure)
        noteIfSuspended(failure)
        guard let raw else { return [] }
        return raw.filter { row in
            guard let place = row["place"], !place.isEmpty, let url = row["url"], !url.isEmpty else {
                return false
            }
            return true
        }
    }

    /// Move to an entry already in this page's session history. One step is the nearest item.
    func goToSessionHistory(forward: Bool, steps: Int) -> WKNavigation? {
        var navigation: WKNavigation?
        live {
            var failure: NSString?
            navigation = ARWebGoToSessionHistory(self, forward, steps, &failure)
            self.noteIfSuspended(failure)
        }
        return navigation
    }

    override func stopLoading() {
        live {
            var failure: NSString?
            ARWebStop(self, &failure)
            self.noteIfSuspended(failure)
        }
    }

    override func evaluateJavaScript(
        _ javaScriptString: String,
        completionHandler: (@MainActor @Sendable (Any?, (any Error)?) -> Void)? = nil
    ) {
        live {
            var failure: NSString?
            let started = AREvaluateJavaScript(self, javaScriptString, completionHandler, &failure)
            guard !started else { return }
            self.noteIfSuspended(failure)
            let handler = completionHandler
            let reason = (failure as String?) ?? "WebKit call failed"
            DispatchQueue.main.async {
                handler?(nil, NSError(
                    domain: NSCocoaErrorDomain, code: NSUserCancelledError,
                    userInfo: [NSLocalizedDescriptionKey: reason]))
            }
        }
    }

    /// Clearing WebKit insets during SwiftUI's appearance flush makes `.task`
    /// treat a garbage pointer as the main executor and aborts launch.
    func scheduleEdgeReveal() {
        // A hidden or parked page has nothing on screen to inset. Touching WebKit here
        // wakes the web process and faults compressed memory back in.
        if isHidden { return }
        if (superview as? PageSurfaceView)?.isParked == true { return }
        guard !revealScheduled else { return }
        revealScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.revealScheduled = false
            if self.isHidden { return }
            if (self.superview as? PageSurfaceView)?.isParked == true { return }
            PageViewport.revealAllEdges(of: self)
        }
    }

    override func layout() {
        super.layout()
        scheduleEdgeReveal()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        scheduleEdgeReveal()
    }

    /// Keep WebKit's actions and target the page that received the click, even in a split.
    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        WebContextMenuChrome.addSelectionCopy(to: menu, for: self)
        WebContextMenuChrome.distinguishTools(
            in: menu, state: (navigationDelegate as? WebController)?.store?.state)
        super.willOpenMenu(menu, with: event)
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        scheduleEdgeReveal()
    }
}

enum PageViewport {
    private static var applying = false

    static func revealAllEdges(of web: WKWebView) {
        if applying { return }
        applying = true
        defer { applying = false }
        // Turn the adjuster off first, otherwise zeroing the inset is overwritten
        // by the same layout pass that noticed a titlebar overlap.
        // macOS 26 removed these private keys. Calling them raises and kills the
        // process while the first page is being attached.
        if #unavailable(macOS 26.0) {
            setBool(false, key: "_automaticallyAdjustsContentInsets", on: web)
            setCGFloat(0, key: "_topContentInset", on: web)
        }
        if #available(macOS 26.0, *) {
            let insets = web.obscuredContentInsets
            if insets.top != 0 || insets.left != 0 || insets.bottom != 0 || insets.right != 0 {
                web.obscuredContentInsets = NSEdgeInsets()
            }
        }
        clearScrollInsets(in: web, depth: 0)
    }

    /// Writes only when the setter exists. The getter name is not a selector, and
    /// `setValue:forKey:` raises `NSUnknownKeyException` for a missing private key.
    /// That exception during the first page layout aborts launch.
    private static func setBool(_ value: Bool, key: String, on object: NSObject) {
        guard canWrite(key, on: object) else { return }
        guard currentBool(key, on: object) != value else { return }
        object.setValue(value, forKey: key)
    }

    private static func canWrite(_ key: String, on object: NSObject) -> Bool {
        let setter = NSSelectorFromString("set\(key.prefix(1).uppercased())\(key.dropFirst()):")
        return object.responds(to: setter)
    }

    private static func currentBool(_ key: String, on object: NSObject) -> Bool? {
        guard let raw = object.value(forKey: key) else { return nil }
        if let value = raw as? Bool { return value }
        if let number = raw as? NSNumber { return number.boolValue }
        return nil
    }

    private static func setCGFloat(_ value: CGFloat, key: String, on object: NSObject) {
        guard canWrite(key, on: object) else { return }
        let current = (object.value(forKey: key) as? NSNumber)?.doubleValue ?? 0
        guard current != Double(value) else { return }
        object.setValue(value, forKey: key)
    }

    /// Some system versions still keep an AppKit scroll view inside the page and
    /// give it the window's automatic content inset. Ancestors are left alone:
    /// this view is not trying to adjust a surrounding scroll view.
    private static func clearScrollInsets(in view: NSView, depth: Int) {
        if depth > 4 { return }
        if let scroll = view as? NSScrollView {
            scroll.automaticallyAdjustsContentInsets = false
            scroll.contentView.automaticallyAdjustsContentInsets = false
            if !isZero(scroll.contentInsets) { scroll.contentInsets = NSEdgeInsets() }
            if !isZero(scroll.scrollerInsets) { scroll.scrollerInsets = NSEdgeInsets() }
            return
        }
        for subview in view.subviews { clearScrollInsets(in: subview, depth: depth + 1) }
    }

    private static func isZero(_ insets: NSEdgeInsets) -> Bool {
        insets.top == 0 && insets.left == 0 && insets.bottom == 0 && insets.right == 0
    }
}

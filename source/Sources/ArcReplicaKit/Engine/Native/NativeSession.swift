import AppKit
import ArcNativeBridge
import ArcReplicaCore

@MainActor private final class NativeSurface: PageSurfaceView {
    var attached: ((NSWindow) -> Void)?
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window { attached?(window) }
    }
}

@MainActor final class NativeSession: BrowserSession {
    private let surface = NativeSurface()
    private let engine: NativeBrowserEngine
    private let profile: BrowserProfile
    private var page: ARNativePage?
    private var requestedURL: URL?
    private var attaching = false
    private var finishedURL: URL?

    init(id: UUID, profile: BrowserProfile, store: BrowserStore, transient: Bool, engine: NativeBrowserEngine)
    {
        self.profile = profile
        self.engine = engine
        super.init(id: id, profileID: profile.id, store: store, transient: transient)
        loading = true
        surface.attached = { [weak self] window in self?.attach(to: window) }
    }

    override var renderView: NSView { surface }
    override var url: URL? { page?.url }
    override var title: String? { page?.title }
    override var pageZoom: Double {
        get { page?.zoom ?? 1 }
        set { page?.zoom = newValue }
    }
    override func goBack() {
        finishedURL = nil
        page?.goBack()
    }
    override func goForward() {
        finishedURL = nil
        page?.goForward()
    }
    override func reload(fromOrigin: Bool = false) {
        finishedURL = nil
        page?.reload()
    }
    override func stopLoading() { page?.stopLoading() }
    override func printPage() { page?.beginPrinting() }

    private func attach(to window: NSWindow) {
        guard !isDisposed, !attaching, page == nil else { return }
        attaching = true
        engine.ensureDirectory(profile) { [weak self, weak window] result in
            guard let self, !self.isDisposed, let window else { return }
            do {
                let directory = try result.get()
                self.page = try self.engine.runtime!.makePage(
                    inDirectory: directory, window: window, hostView: self.surface)
                self.page?.stateChanged = { [weak self] in self?.refresh() }
                if let url = self.requestedURL { self.page?.load(url) }
                self.refresh()
            } catch {
                self.failure = "原生页面初始化失败。"
                self.loading = false
                self.onFailure?(error)
            }
        }
    }

    override func load(_ request: URLRequest) {
        guard !isDisposed, let url = request.url else { return }
        guard engine.permits(url) else {
            failure = "此实验会话只允许本地验证页面。"
            loading = false
            return
        }
        requestedURL = url
        finishedURL = nil
        failure = nil
        loading = true
        page?.load(url)
    }

    private func refresh() {
        guard !isDisposed, let page else { return }
        if loading != page.loading { loading = page.loading }
        if progress != page.progress { progress = page.progress }
        if canBack != page.canGoBack { canBack = page.canGoBack }
        if canForward != page.canGoForward { canForward = page.canGoForward }
        guard let url = page.url, engine.permits(url),
            url.absoluteString != "about:blank" || requestedURL?.absoluteString == "about:blank"
        else { return }
        updatePageInfo()
        if !loading, finishedURL != url {
            finishedURL = url
            if !transient { store?.update(self, finished: true) }
            onFinish?()
        }
    }

    override func dispose() {
        guard !isDisposed else { return }
        super.dispose()
        surface.attached = nil
        page?.stateChanged = nil
        page?.close()
        page = nil
    }
}

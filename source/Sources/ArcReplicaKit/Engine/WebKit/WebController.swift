import AppKit
import ArcNativeBridge
import ArcReplicaCore
import Combine
import WebKit

@MainActor
private final class OnceFlag {
    private var taken = false
    func take() -> Bool {
        if taken { return false }
        taken = true
        return true
    }
}

@MainActor
final class WebController: BrowserSession, WKNavigationDelegate, WKUIDelegate {
    // WebKit puts a bottom-docked inspector at y = 0 and the page above it.
    // Only their immediate parent needs AppKit's bottom-left origin. The outer
    // WebPageHost stays flipped and PageSurfaceView still pins undocked pages.
    private final class WebKitSurface: PageSurfaceView {
        override var isFlipped: Bool { false }
    }

    private(set) var web: WKWebView
    private let surface = WebKitSurface()
    private let profileDataStore: WKWebsiteDataStore
    private(set) var isolatedSpace: UUID?
    var transientWebsiteSpace: UUID?
    private var openerTabID: UUID?
    private var requestedURL: URL?
    /// The last request handed to WebKit, including the link's `Referer`. A retry that
    /// keeps only the URL drops that header and fails signed or origin-referrer downloads.
    private var replayRequest: URLRequest?
    private var loadGeneration = 0
    let privateSession: Bool
    var openWindowChild: ((WKWebViewConfiguration) -> WebController?)?
    var closeLittleChild: ((_ discardingEmptyTab: Bool) -> Void)?
    private var installedRuleList: WKContentRuleList?

    var websiteSpace: UUID? {
        if transient { return transientWebsiteSpace }
        guard let store, let tab = store.tab(id) else { return nil }
        return store.websiteSpace(for: tab)
    }
    var observers: [NSKeyValueObservation] = []
    private static let audioKeyPath = "_isPlayingAudio"
    private var observingAudio = false
    /// True once WebKit has accepted the navigation this controller asked for.
    /// The initial empty document does not count; hiding before acceptance drops the load.
    private var navigationAccepted = false
    /// `load` ran before this view was in a window. WebKit drops that request.
    private var loadMissedWindow = false
    private var renderingHeld = false
    private var mediaSuspended = false
    // Popups can inherit their opener's preferences. Activity is owned by this tab.
    private let pagePreferences = WKPreferences()
    private static let defaultInactiveScheduling = WKPreferences().inactiveSchedulingPolicy
    private var applyingActivity = false
    /// In-place WebKit suspension. Hiding and the animation script are not enough:
    /// workers and the GPU process keep running until the page itself is suspended.
    private enum ProcessFreeze { case live, freezing, frozen, thawing }
    private var processFreeze: ProcessFreeze = .live
    private var freezeWanted = false
    private var freezeTask: Task<Void, Never>?
    /// The store shares a single wake-up across all pages following the visit clock.
    private(set) var trackedVisitAge: VisitAge?
    /// Ignore replies from a superseded suspension, resume, or detached web view.
    private var activityGeneration = 0
    private var scriptQuietAt = Date.distantPast
    private var resumeWaiters: [() -> Void] = []
    private let messageProxy = WebPageMessageProxy()
    private var needsOriginReload = false
    /// Enforced `Content-Security-Policy` on the main document includes `'strict-dynamic'`.
    /// Set from the response, consumed once `didCommit` can reach the page world.
    private var pageUsesStrictDynamic = false
    private var originReloadRequested = false
    /// WebKit killed the content process. `reload()` on that view often has no document
    /// left to refresh, so recovery and the reload button both replay the last request.
    private var webProcessDied = false
    /// One automatic replay for this attempt. A second death keeps the existing message.
    private var webProcessRecovered = false
    private var automaticReplayInFlight = false
    private var recoveringWebProcess = false
    private static let resourceFailureHandler = "arcResourceFailed"
    /// Element `error` events miss webpack's chunk loader. A hung script is removed after
    /// `chunkLoadTimeout` with a synthetic `{type:'timeout'}` and no DOM event; a 200 that
    /// is not the chunk is `{type:'missing'}` on `load`. Both surface as an unhandled
    /// `ChunkLoadError`. Dynamic `import()` rejects with a TypeError and often no element
    /// event either. The page world sees that rejection; this isolated world does not.
    private static let resourceFailureObserver = WKUserScript(
        source: """
            (() => {
              const report = () => window.webkit.messageHandlers.\(resourceFailureHandler).postMessage(true);
              let watchingPageShow = false;
              const arm = () => {
                report();
                if (watchingPageShow) return;
                watchingPageShow = true;
                addEventListener('pageshow', event => { if (event.persisted) report(); });
              };
              function failed(event) {
                let main = false;
                try { main = window.top === window; } catch (e) {}
                if (!main) return;
                const resource = event.target;
                const script = resource instanceof HTMLScriptElement && resource.src;
                const preload = resource instanceof HTMLLinkElement && resource.relList.contains('preload')
                  && (resource.as === 'script' || resource.as === 'style');
                const link = resource instanceof HTMLLinkElement && resource.href &&
                  (resource.relList.contains('stylesheet') || resource.relList.contains('modulepreload') || preload);
                if (!event.isTrusted || !(script || link)) return;
                removeEventListener('error', failed, true);
                arm();
              }
              addEventListener('error', failed, true);
            })();
            """,
        injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .defaultClient)
    /// Page-world only: promise rejections stay in the realm that rejected them.
    /// Any host, any frame. A payment button and a route split are the same failure.
    private static let chunkLoadFailureSignal = WKUserScript(
        source: #"""
            (() => {
              function messageOf(reason) {
                if (typeof reason === 'string') return reason;
                if (reason && typeof reason === 'object' && typeof reason.message === 'string') return reason.message;
                return '';
              }
              function chunkFailed(reason) {
                const name = reason && typeof reason === 'object' ? reason.name : '';
                if (name === 'ChunkLoadError') return true;
                return /(?:Loading(?: CSS)? chunk \S+ failed|Failed to fetch dynamically imported module|error loading dynamically imported module|Importing a module script failed)/i
                  .test(messageOf(reason));
              }
              let failed = false;
              const report = () => {
                failed = true;
                try { window.webkit.messageHandlers.\#(resourceFailureHandler).postMessage(true); } catch (e) {}
              };
              // about:srcdoc inherits the parent's nonce policy. WebKit drops the nonce while
              // parsing that fragment, then refuses the inline script. Keep every script that
              // already named a nonce used by this document, and insert it again so the policy
              // still sees the nonce. Scripts without a matching nonce stay blocked.
              const nativeSrcdoc = Object.getOwnPropertyDescriptor(HTMLIFrameElement.prototype, 'srcdoc');
              const nativeSetAttribute = Element.prototype.setAttribute;
              function pageNonces() {
                const found = new Set();
                for (const script of document.scripts) if (script.nonce) found.add(script.nonce);
                return found;
              }
              function executable(attrs) {
                const type = /\btype\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))/i.exec(attrs);
                const value = (type ? (type[1] ?? type[2] ?? type[3] ?? '') : '').trim().toLowerCase();
                return !value || value === 'text/javascript' || value === 'application/javascript'
                  || value === 'text/ecmascript' || value === 'module';
              }
              function planSrcdoc(frame, html) {
                if (typeof html !== 'string') return null;
                if (frame.hasAttribute('sandbox')) {
                  const tokens = (frame.getAttribute('sandbox') || '').split(/\s+/);
                  if (!tokens.includes('allow-scripts') || !tokens.includes('allow-same-origin')) return null;
                }
                const allowed = pageNonces();
                if (!allowed.size || !/<script\b/i.test(html)) return null;
                const scripts = [];
                const stripped = html.replace(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi, (full, attrs, body) => {
                  if (!executable(attrs)) return full;
                  const nonce = /\bnonce\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+))/i.exec(attrs);
                  const value = nonce ? (nonce[1] ?? nonce[2] ?? nonce[3] ?? '') : '';
                  if (!allowed.has(value)) return full;
                  const fields = {};
                  const re = /([^\s=\/>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?/g;
                  let match;
                  while ((match = re.exec(attrs))) {
                    const name = match[1].toLowerCase();
                    if (name === 'nonce') continue;
                    fields[name] = match[2] ?? match[3] ?? match[4] ?? '';
                  }
                  scripts.push({ nonce: value, fields, body });
                  return '';
                });
                if (!scripts.length) return null;
                return { html: stripped, scripts };
              }
              function restore(frame, scripts) {
                let doc;
                try { doc = frame.contentDocument; } catch (e) { return; }
                if (!doc) return;
                const parent = doc.head || doc.body || doc.documentElement;
                if (!parent) return;
                for (const item of scripts) {
                  const el = doc.createElement('script');
                  el.nonce = item.nonce;
                  for (const name of Object.keys(item.fields)) {
                    if (name === 'src') el.src = item.fields[name];
                    else el.setAttribute(name, item.fields[name]);
                  }
                  if (!item.fields.src) el.textContent = item.body;
                  parent.appendChild(el);
                }
              }
              function assignSrcdoc(frame, value) {
                const plan = planSrcdoc(frame, value);
                if (!plan) return value;
                frame.addEventListener('load', () => restore(frame, plan.scripts), { once: true });
                return plan.html;
              }
              if (nativeSrcdoc && nativeSrcdoc.set) {
                let applying = false;
                Object.defineProperty(HTMLIFrameElement.prototype, 'srcdoc', {
                  configurable: true,
                  enumerable: nativeSrcdoc.enumerable,
                  get: nativeSrcdoc.get,
                  set(value) {
                    const next = applying ? value : assignSrcdoc(this, value);
                    applying = true;
                    try { nativeSrcdoc.set.call(this, next); }
                    finally { applying = false; }
                  }
                });
                Element.prototype.setAttribute = function(name, value) {
                  if (!applying && this instanceof HTMLIFrameElement && String(name).toLowerCase() === 'srcdoc') {
                    value = assignSrcdoc(this, value);
                  }
                  return nativeSetAttribute.call(this, name, value);
                };
              }
              // A nonce plus 'strict-dynamic' lets a trusted script load the next one.
              // WebKit does not keep that trust across a microtask, so a loader that
              // does document.createElement('script') without copying the nonce is
              // refused, and the loader reports a failed script. Copy the nonce this
              // document already published. Do not invent one, and do not stamp a
              // document whose policy never opted into strict-dynamic.
              let strictDynamic = false;
              function policyHasStrictDynamic(text) {
                return /(?:^|;)\s*(?:default-src|script-src(?:-elem)?)\b[^;]*'strict-dynamic'/i
                  .test(String(text || ''));
              }
              function noteStrictDynamic() { strictDynamic = true; }
              window.__arcNoteStrictDynamic = noteStrictDynamic;
              function scanMeta() {
                const metas = document.getElementsByTagName('meta');
                for (let i = 0; i < metas.length; i++) {
                  const meta = metas[i];
                  if ((meta.httpEquiv || '').toLowerCase() === 'content-security-policy'
                    && policyHasStrictDynamic(meta.content)) noteStrictDynamic();
                }
              }
              scanMeta();
              const metaObserver = new MutationObserver(() => {
                scanMeta();
                if (strictDynamic) metaObserver.disconnect();
              });
              metaObserver.observe(document, { childList: true, subtree: true });
              function nonceIn(doc) {
                const scripts = doc && doc.scripts;
                if (!scripts) return '';
                for (let i = 0; i < scripts.length; i++) {
                  if (scripts[i].nonce) return scripts[i].nonce;
                }
                return '';
              }
              function stamp(script) {
                if (!strictDynamic || !script || script.nonce) return;
                const nonce = nonceIn(script.ownerDocument);
                if (nonce) script.nonce = nonce;
              }
              const nativeCreate = Document.prototype.createElement;
              Document.prototype.createElement = function(name) {
                const el = nativeCreate.apply(this, arguments);
                if (String(name).toLowerCase() === 'script') stamp(el);
                return el;
              };
              const nativeAppend = Node.prototype.appendChild;
              Node.prototype.appendChild = function(node) {
                if (node instanceof HTMLScriptElement) stamp(node);
                return nativeAppend.call(this, node);
              };
              const nativeInsert = Node.prototype.insertBefore;
              Node.prototype.insertBefore = function(node, child) {
                if (node instanceof HTMLScriptElement) stamp(node);
                return nativeInsert.call(this, node, child);
              };
              const retriedScripts = new WeakSet();
              addEventListener('securitypolicyviolation', (event) => {
                if (!policyHasStrictDynamic(event.originalPolicy)) return;
                const directive = event.effectiveDirective || '';
                if (directive !== 'script-src' && directive !== 'script-src-elem') return;
                noteStrictDynamic();
                const url = event.blockedURI || '';
                if (!/^https?:/i.test(url)) return;
                const nonce = nonceIn(document);
                if (!nonce) return;
                for (const script of document.scripts) {
                  if (script.src !== url || script.nonce || retriedScripts.has(script)) continue;
                  retriedScripts.add(script);
                  const again = nativeCreate.call(document, 'script');
                  again.nonce = nonce;
                  again.src = url;
                  script.replaceWith(again);
                  return;
                }
              });
              addEventListener('unhandledrejection', (event) => {
                if (chunkFailed(event.reason)) report();
              });
              addEventListener('pageshow', (event) => { if (event.persisted && failed) report(); });
            })();
            """#,
        injectionTime: .atDocumentStart, forMainFrameOnly: false)

    /// WebKit refuses header values outside Latin-1 with `TypeError: Type error`. Chrome reports
    /// the same restriction more clearly and also refuses the call. Sites still put UTF-8 names
    /// into headers (`x-login`, upload names, bot tokens). Encode those code points as UTF-8 bytes
    /// in the 0x00–0xFF range WebKit already accepts. Every value also drops octets that are not
    /// legal header field content: NUL, C0 controls other than HTAB, and DEL. Yuque's gateway
    /// answers those with a generic 400 page, which the site then shows as a network error.
    /// Printable ASCII and the remaining Latin-1 bytes stay as they are.
    private static let headerValueCompatibility = WKUserScript(
        source: #"""
            (() => {
              function illegalHeaderByte(byte) {
                return byte === 0x7F || (byte < 0x20 && byte !== 0x09);
              }
              function fromBytes(bytes) {
                let out = '';
                const chunk = 0x8000;
                for (let i = 0; i < bytes.length; i += chunk) {
                  out += String.fromCharCode.apply(null, bytes.subarray(i, i + chunk));
                }
                return out;
              }
              function asByteString(value) {
                if (typeof value !== 'string') return value;
                let unicode = false;
                let illegal = false;
                for (let i = 0; i < value.length; i++) {
                  const code = value.charCodeAt(i);
                  if (code > 0xFF) unicode = true;
                  else if (illegalHeaderByte(code)) illegal = true;
                  if (unicode && illegal) break;
                }
                if (!unicode && !illegal) return value;
                // One character at a time copies the whole string on every append.
                // A long header value then wedges the web process until it is killed.
                if (unicode) {
                  const encoded = new TextEncoder().encode(value);
                  const kept = new Uint8Array(encoded.length);
                  let n = 0;
                  for (const byte of encoded) if (!illegalHeaderByte(byte)) kept[n++] = byte;
                  return fromBytes(kept.subarray(0, n));
                }
                const kept = new Uint8Array(value.length);
                let n = 0;
                for (let i = 0; i < value.length; i++) {
                  const code = value.charCodeAt(i);
                  if (!illegalHeaderByte(code)) kept[n++] = code;
                }
                return fromBytes(kept.subarray(0, n));
              }
              function sanitizeInit(headers) {
                if (headers == null || headers instanceof Headers) return headers;
                if (Array.isArray(headers)) {
                  return headers.map(pair => (Array.isArray(pair) && pair.length >= 2)
                    ? [pair[0], asByteString(pair[1])] : pair);
                }
                if (typeof headers === 'object') {
                  const copy = {};
                  for (const key of Object.keys(headers)) {
                    const value = headers[key];
                    if (value != null) copy[key] = asByteString(value);
                  }
                  return copy;
                }
                return headers;
              }
              const nativeSetHeader = XMLHttpRequest.prototype.setRequestHeader;
              XMLHttpRequest.prototype.setRequestHeader = function(name, value) {
                return nativeSetHeader.call(this, name, asByteString(value));
              };
              const NativeHeaders = window.Headers;
              const nativeAppend = NativeHeaders.prototype.append;
              const nativeHeaderSet = NativeHeaders.prototype.set;
              NativeHeaders.prototype.append = function(name, value) {
                return nativeAppend.call(this, name, asByteString(value));
              };
              NativeHeaders.prototype.set = function(name, value) {
                return nativeHeaderSet.call(this, name, asByteString(value));
              };
              function HeadersCompat(init) { return new NativeHeaders(sanitizeInit(init)); }
              HeadersCompat.prototype = NativeHeaders.prototype;
              Object.setPrototypeOf(HeadersCompat, NativeHeaders);
              window.Headers = HeadersCompat;
              const NativeRequest = window.Request;
              function RequestCompat(input, init) {
                if (init && init.headers != null) {
                  init = Object.assign({}, init, { headers: sanitizeInit(init.headers) });
                }
                return new NativeRequest(input, init);
              }
              RequestCompat.prototype = NativeRequest.prototype;
              Object.setPrototypeOf(RequestCompat, NativeRequest);
              window.Request = RequestCompat;
              const nativeFetch = window.fetch;
              window.fetch = function(input, init) {
                if (init && init.headers != null) {
                  init = Object.assign({}, init, { headers: sanitizeInit(init.headers) });
                }
                return nativeFetch.call(this, input, init);
              };
            })();
            """#,
        injectionTime: .atDocumentStart, forMainFrameOnly: false)
    private let pageIcons = PageFaviconLoader()
    /// Pending automatic fill; cancelled when the next navigation starts.
    var autoFillTask: Task<Void, Never>?
    var websiteAutomationTask: Task<WebsiteAutomationFailure?, Never>?
    var scheduledAutomationAddress: String?
    var runningWebsiteID: UUID?
    var websiteClickMayNavigate = false
    private var boostInstalled = false
    private var allowedFileDirectory: URL?
    private(set) var navigationGeneration = 0
    var canCountPageMatches: Bool {
        !isDisposed && !webProcessDied && processFreeze == .live && !freezeWanted && !web.isLoading && web.url != nil
    }
    private var pendingCookieNavigation: WKNavigation?
    private var nextMainURL: URL?
    private func finishCookieNavigation(_ navigation: WKNavigation? = nil) {
        guard let pendingCookieNavigation, navigation == nil || pendingCookieNavigation === navigation else {
            return
        }
        self.pendingCookieNavigation = nil
        store?.cookieNavigation(profileID, tab: id, waitingFor: nil)
    }
    var credentialDocument: String?
    var isChoosingPassword = false

    init(
        id: UUID = UUID(), profileID: UUID, store: BrowserStore?, dataStore: WKWebsiteDataStore,
        transient: Bool = false, privateSession: Bool = false, popup: WKWebViewConfiguration? = nil,
        isolatedSpace: UUID? = nil
    ) {
        profileDataStore = dataStore
        self.privateSession = privateSession
        self.isolatedSpace = isolatedSpace
        web = Self.makeWebView(
            popup?.websiteDataStore ?? dataStore, proxy: messageProxy, store: transient ? nil : store,
            cacheStore: store, profile: profileID, preferences: pagePreferences, space: isolatedSpace, popup: popup)
        super.init(id: id, profileID: profileID, store: store, transient: transient)
        messageProxy.controller = self
        attachWebView()
        onAudioChanged = { [weak self] _ in
            self?.applyPageActivity(applicationActive: NSApp.isActive)
        }
        if popup != nil { store?.contentRules.prepare(self) }
    }

    private static func makeWebView(
        _ dataStore: WKWebsiteDataStore, proxy: WebPageMessageProxy, store: BrowserStore?,
        cacheStore: BrowserStore? = nil,
        profile: UUID, preferences: WKPreferences, space: UUID? = nil, popup: WKWebViewConfiguration? = nil
    ) -> WKWebView {
        let configuration = popup ?? WebKitBrowserEngine.configuration(dataStore: dataStore)
        configuration.preferences = preferences
        // WebKit supplies the opener relationship and ephemeral store. Give the child its own handlers.
        if popup != nil { configuration.userContentController = WKUserContentController() }
        if #available(macOS 15.4, *), let store {
            configuration.webExtensionController =
                store.webExtensions.scope(
                    profile: profile, space: space, dataStore: dataStore
                ).controller
        }
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        // isInspectable allows remote inspection; the native context-menu action needs developer extras.
        if configuration.preferences.responds(to: NSSelectorFromString("_setDeveloperExtrasEnabled:")) {
            configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")
        }
        if #available(macOS 14.0, *) {
            let page = WKWebpagePreferences()
            page.allowsContentJavaScript = true
            configuration.defaultWebpagePreferences = page
        }
        // The controller retains its handler; the proxy keeps the cycle weak.
        configuration.userContentController.add(
            proxy, contentWorld: .defaultClient, name: Self.credentialHandlerName)
        configuration.userContentController.add(
            proxy, contentWorld: .defaultClient, name: Self.resourceFailureHandler)
        configuration.userContentController.add(
            proxy, contentWorld: .defaultClient, name: Self.findChangeHandler)
        // Same name, page world. Promise rejections are not visible from defaultClient.
        configuration.userContentController.add(proxy, name: Self.resourceFailureHandler)
        // Must run before the page, and in every frame: Yuque and the same family of sites put a
        // non-Latin-1 account or token into a request header. WebKit then rejects fetch and XHR
        // with "Type error" before the request is sent.
        configuration.userContentController.addUserScript(Self.headerValueCompatibility)
        configuration.userContentController.addUserScript(Self.chunkLoadFailureSignal)
        configuration.userContentController.addUserScript(Self.resourceFailureObserver)
        configuration.userContentController.addUserScript(Self.credentialObserver)
        configuration.userContentController.addUserScript(Self.muteObserver)
        configuration.userContentController.addUserScript(PageRenderingHold.userScript)
        // Shares one cache and one rule table for every page of this workspace, private and
        // transient pages included: they have no workspace state but use the same cache.
        if let store = cacheStore {
            store.staticResourceCache.update(rules: store.state.staticResourceCacheRules ?? [])
            store.staticResourceCache.install(on: configuration)
        }
        return PageWebView(frame: .zero, configuration: configuration)
    }

    private func attachWebView() {
        web.frame = NSRect(origin: .zero, size: surface.bounds.size)
        // Width and height stay flexible, margins stay fixed. PageSurfaceView
        // pins the frame again on every layout so a missed autoresize cannot
        // leave the page hanging out of the clip.
        web.autoresizingMask = [.width, .height]
        surface.addSubview(web)
        (web as? PageWebView)?.whenLive = { [weak self] body in
            self?.performOnLivePage(body) ?? body()
        }
        // A script call can still observe WebKit as suspended after our state says live.
        // Resume again instead of letting the exception abort the process.
        (web as? PageWebView)?.noteSuspended = { [weak self] in
            guard let self else { return }
            self.freezeWanted = false
            self.freezeTask?.cancel()
            if self.processFreeze != .frozen { self.processFreeze = .frozen }
            DispatchQueue.main.async { [weak self] in self?.beginThaw() }
        }
        (web as? PageWebView)?.scheduleEdgeReveal()
        web.navigationDelegate = self
        web.uiDelegate = self
        surface.onHierarchyChange = { [weak self] in
            guard let self else { return }
            self.applyPageActivity(applicationActive: NSApp.isActive)
            self.resumeLoadIfWindowAppeared()
        }
        clipWebViewToVisibleRect()
        pageIcons.attach(to: self)
        web.allowsBackForwardNavigationGestures = true
        web.isInspectable = true
        observeAudio()
        observers = [
            web.observe(\.estimatedProgress, options: [.new]) { [weak self] web, _ in
                Task { @MainActor in self?.refresh(web) }
            },
            web.observe(\.isLoading, options: [.new]) { [weak self] web, _ in
                Task { @MainActor in self?.refresh(web) }
            },
            web.observe(\.canGoBack, options: [.new]) { [weak self] web, _ in
                Task { @MainActor in self?.refresh(web) }
            },
            web.observe(\.canGoForward, options: [.new]) { [weak self] web, _ in
                Task { @MainActor in self?.refresh(web) }
            },
            web.observe(\.title, options: [.new]) { [weak self] web, _ in
                Task { @MainActor in
                    guard let self, web === self.web else { return }
                    if self.transient { self.objectWillChange.send() }
                    self.updatePageInfo()
                }
            },
            web.observe(\.url, options: [.new]) { [weak self] web, _ in
                Task { @MainActor in
                    guard let self, web === self.web else { return }
                    if self.transient { self.objectWillChange.send() }
                    self.updatePageInfo()
                    if self.store?.websiteRecording?.address != self.websiteAutomationAddress {
                        self.store?.cancelWebsiteRecording(on: self)
                    }
                    if !web.isLoading { self.scheduleWebsiteAutomation() }
                }
            },
        ]
    }

    fileprivate func receive(_ message: WKScriptMessage) {
        guard !isDisposed, message.webView === web else { return }
        // A chunk failure inside a nested frame is the same broken module graph.
        if message.name == Self.resourceFailureHandler {
            needsOriginReload = true
            return
        }
        guard message.frameInfo.isMainFrame else { return }
        if message.name == Self.findChangeHandler, let token = message.body as? String {
            store?.pageFind.contentsChanged(in: self, requestID: token)
            return
        }
        if message.name == Self.credentialHandlerName { receiveCredential(message) }
    }
    override var renderView: NSView { surface }
    override var url: URL? { web.url }
    override var title: String? { web.title }
    override var supportsFind: Bool { true }
    override var pageZoom: Double {
        get { web.pageZoom }
        set { web.pageZoom = newValue }
    }
    override func goBack() {
        websiteClickMayNavigate = false
        web.goBack()
    }
    override func goForward() {
        websiteClickMayNavigate = false
        web.goForward()
    }
    override func pageHistory() -> [PageHistoryEntry] {
        guard !isDisposed, let page = web as? PageWebView else { return [] }
        return PageHistoryEntry.list(from: page.sessionHistoryRows())
    }
    override func go(toHistory place: PageHistoryEntry.Place, steps: Int) {
        guard !isDisposed, steps > 0 else { return }
        let forward: Bool
        switch place {
        case .back: forward = false
        case .forward: forward = true
        case .current: return
        }
        websiteClickMayNavigate = false
        _ = (web as? PageWebView)?.goToSessionHistory(forward: forward, steps: steps)
    }
    override func reload(fromOrigin: Bool = false) {
        guard !isDisposed else { return }
        websiteClickMayNavigate = false
        webProcessRecovered = false
        automaticReplayInFlight = false
        // After a provisional failure WebKit has either no document or the previous one.
        // Retry the failed destination without resubmitting a form.
        if webProcessDied || (failure != nil && canReplayLastRequest) {
            replayLastRequest(fromOrigin: fromOrigin)
            return
        }
        if fromOrigin {
            originReloadRequested = true
            if web.reloadFromOrigin() == nil { originReloadRequested = false }
        } else {
            web.reload()
        }
    }
    override func stopLoading() {
        loadGeneration &+= 1
        web.stopLoading()
    }
    override func staticResourceCacheRulesChanged(_ script: String) {
        guard !isDisposed else { return }
        web.evaluateJavaScript(script)
    }
    override func printPage() { web.printOperation(with: .shared).run() }
    override func find(_ text: String, backward: Bool, completion: @escaping (Bool) -> Void) {
        let configuration = WKFindConfiguration()
        configuration.backwards = backward
        configuration.wraps = true
        performOnLivePage { [weak self] in
            guard let self else {
                completion(false)
                return
            }
            self.web.find(text, configuration: configuration) { completion($0.matchFound) }
        }
    }
    override func dispose() {
        guard !isDisposed else { return }
        detachWebView()
        super.dispose()
    }

    private func detachWebView() {
        store?.pageFind.documentChanged(self)
        store?.cancelWebsiteRecording(on: self)
        resetWebsiteAutomation()
        needsOriginReload = false
        originReloadRequested = false
        pageIcons.cancel()
        finishCookieNavigation()
        invalidateCredentialTarget()
        nextMainURL = nil
        let wasFrozen = processFreeze == .frozen || processFreeze == .freezing
        activityGeneration += 1
        freezeTask?.cancel()
        freezeTask = nil
        trackedVisitAge = nil
        freezeWanted = false
        resumeWaiters.removeAll()
        (web as? PageWebView)?.whenLive = nil
        (web as? PageWebView)?.noteSuspended = nil
        processFreeze = .live
        if wasFrozen { resumeWebProcess { _ in } }
        web.navigationDelegate = nil
        web.uiDelegate = nil
        observers.forEach { $0.invalidate() }
        observers.removeAll()
        stopObservingAudio()
        // stopLoading throws once the page is suspended. Resuming above is enough to let it die.
        if !wasFrozen { web.stopLoading() }
        web.removeFromSuperview()
    }

    private func destinationSpace(for url: URL) -> UUID? {
        if privateSession { return nil }
        // These documents and downloads belong to the WebKit context that created them.
        if ["about", "blob", "data"].contains(url.scheme?.lowercased()) { return isolatedSpace }
        return store?.isolatesWebsite(url, profileID: profileID) == true ? websiteSpace : nil
    }

    @discardableResult private func switchWebsiteStore(for url: URL) -> Bool {
        guard let store else { return false }
        let destination = destinationSpace(for: url)
        guard destination != isolatedSpace else { return false }
        let data =
            destination.map { store.websiteDataStore(profileID: profileID, spaceID: $0) } ?? profileDataStore
        let zoom = web.pageZoom
        detachWebView()
        isolatedSpace = destination
        navigationAccepted = false
        renderingHeld = false
        mediaSuspended = false
        processFreeze = .live
        freezeWanted = false
        web = Self.makeWebView(
            data, proxy: messageProxy, store: transient ? nil : store,
            profile: profileID, preferences: pagePreferences, space: destination)
        installedRuleList = nil
        web.pageZoom = zoom
        attachWebView()
        if !transient { store.refreshExtensionTabs() }
        boostInstalled = false
        audioPlaying = false
        // The replacement web view starts unmuted; re-apply the tab's choice to it.
        if muted { applyMute() }
        refresh(web)
        return true
    }

    func synchronizeWebsiteSpace(rulesChanged: Bool = false) {
        guard !isDisposed, !privateSession,
            rulesChanged || (isolatedSpace != nil && isolatedSpace != websiteSpace),
            let url = (web.isLoading ? requestedURL : web.url) ?? requestedURL ?? web.url,
            destinationSpace(for: url) != isolatedSpace
        else { return }
        // A policy change starts a fresh navigation, never replay a form or old Cookie headers.
        load(url.absoluteString)
    }

    func refresh(_ web: WKWebView) {
        guard !isDisposed, web === self.web else { return }
        if loading != web.isLoading { loading = web.isLoading }
        if progress != web.estimatedProgress { progress = web.estimatedProgress }
        if canBack != web.canGoBack { canBack = web.canGoBack }
        if canForward != web.canGoForward { canForward = web.canGoForward }
    }

    override var keepsRunningWhenIdle: Bool {
        audioPlaying || nowPlayingSession || capturingMedia || pictureInPicture || residentDocument
    }

    private var keepsTabActive: Bool {
        guard !transient, let tab = store?.tab(id), tab.profileID == profileID else { return false }
        return tab.isKeptActive
    }

    /// The document on screen, or the address still being requested. A committed http(s)
    /// page wins, so leaving a configured site for somewhere else is allowed to rest.
    private var residentDocument: Bool {
        if keepsTabActive { return true }
        guard let store else { return false }
        if let url = web.url, let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
            return store.state.keepsResident(url)
        }
        if let requestedURL { return store.state.keepsResident(requestedURL) }
        if let tab = store.tab(id) { return store.state.keepsResident(tab.url) }
        return false
    }

    /// Leaving a tab or the foreground keeps the process active for fifteen minutes.
    /// After that the rendering script runs, animations pause, and the page suspends.
    /// An hour without a visit hides the view so WebKit may kill the inactive process.
    /// Playback, capture, and picture in picture stay live.
    func applyPageActivity(applicationActive: Bool, refreshDocument: Bool = false) {
        guard !isDisposed, !applyingActivity else { return }
        applyingActivity = true
        // Recovery loads a new document, which calls back into this method.
        // Clear the flag first so that callback is not dropped.
        defer {
            applyingActivity = false
            recoverWebProcessIfShowing()
        }
        let policy = activityPolicy(applicationActive: applicationActive)
        let stage = transient || policy.resident || policy.keepActive ? nil : policy.visitAge
        if trackedVisitAge != stage {
            trackedVisitAge = stage
            store?.requestVisitScan()
        }
        let scheduling: WKPreferences.InactiveSchedulingPolicy =
            policy.keepActive ? .none : Self.defaultInactiveScheduling
        if pagePreferences.inactiveSchedulingPolicy != scheduling {
            pagePreferences.inactiveSchedulingPolicy = scheduling
        }
        let hold = policy.holdsRendering
        freezeWanted = hold
        // isHidden and script both reach into WebKit. A suspended page throws on those calls,
        // so they run only while the process is live, or after it has been resumed.
        // Decide again when the closure runs. A hide captured while the page was
        // off-screen must not run after that page has been put on screen.
        let applyVisibility = { [weak self] in
            guard let self, self.processFreeze == .live else { return }
            let hide = self.activityPolicy(applicationActive: NSApp.isActive).hidesWebView
            if hide {
                if !self.web.isHidden { self.web.isHidden = true }
            } else {
                let wasHidden = self.web.isHidden
                if wasHidden { self.web.isHidden = false }
                // A frame applied while hidden commits the old layer height.
                // After the view is shown again the rest of the host stays the
                // empty page background — a mask over the lower part of the page.
                self.pinWebViewToSurface(force: wasHidden)
            }
        }
        if hold {
            // A page suspended in place cannot be hidden: WebKit throws. Thaw first,
            // then this method hides it and the process may be killed as inactive.
            if processFreeze != .live, activityPolicy(applicationActive: NSApp.isActive).hidesWebView {
                resumeWaiters.append { [weak self] in
                    self?.applyPageActivity(applicationActive: NSApp.isActive)
                }
                beginThaw()
                return
            }
            if processFreeze == .live {
                applyVisibility()
                prepareRest(refreshDocument: refreshDocument)
                return
            }
            return
        }
        let release = { [weak self] in
            guard let self else { return }
            applyVisibility()
            self.syncRenderingHold(false, refreshDocument: refreshDocument)
            PageRenderingHold.setAnimationsPaused(false, on: self.web)
            self.syncMediaSuspension(false)
        }
        if processFreeze == .live {
            release()
        } else {
            resumeWaiters.append(release)
            beginThaw()
        }
    }

    /// Selected tab and the other split pane. The host often mounts a frame later.
    private var isCurrentPane: Bool {
        guard !transient, !isDisposed, let store else { return false }
        return store.contentAlreadyShows(id)
    }

    /// Read the live controller only while the activity list is visible.
    func activityDetails(for tab: BrowserTab, now: Date) -> TabActivityDetails {
        let policy = activityPolicy(applicationActive: NSApp.isActive)
        if webProcessDied { return TabActivityDetails("已停止", "网页进程退出") }
        let status: String
        if processFreeze == .frozen { status = "已挂起" }
        else if web.isHidden { status = "已隐藏" }
        else if renderingHeld { status = "暂停渲染" }
        else if loading { status = "加载中" }
        else { status = policy.beingViewed ? "活动" : "后台" }

        var reasons: [String] = []
        if policy.beingViewed { reasons.append("正在查看") }
        if policy.keepActive { reasons.append("保持Active") }
        else if policy.resident { reasons.append("常驻网站") }
        if policy.playingAudio { reasons.append("媒体播放") }
        if policy.capturingMedia { reasons.append("媒体采集") }
        if policy.pictureInPicture { reasons.append("画中画") }
        if !reasons.isEmpty { return TabActivityDetails(status, reasons.joined(separator: " · ")) }
        if failure != nil { return TabActivityDetails(status, "载入失败") }
        if policy.awaitingNavigationStart { return TabActivityDetails(status, "等待载入") }
        guard let store else { return TabActivityDetails(status, "") }
        let budget = store.visitBudget(for: id)
        let age = PageActivityPolicy.visitAge(lastUsedAt: tab.lastUsedAt, now: now, budget: budget)
        let reason = policy.currentPane ? "当前窗格" : age == .expired ? "暖缓存" : "近期访问"
        return TabActivityDetails(
            status, reason,
            rest: age == .recent ? tab.lastUsedAt.addingTimeInterval(budget.live) : nil,
            eviction: policy.currentPane || age == .expired ? nil : tab.lastUsedAt.addingTimeInterval(budget.inactive))
    }

    private func activityPolicy(applicationActive: Bool) -> PageActivityPolicy {
        // No window yet is not the same as a minimized window. Holding here suspends
        // the document before it is on screen, which is the inactive memory limit.
        let waitingForWindow = isCurrentPane && web.window == nil
        let lastUsed = store?.tab(id)?.lastUsedAt
        let budget = store?.visitBudget(for: id) ?? PageActivityPolicy.budget(rank: 0, strain: .calm)
        return PageActivityPolicy(
            presented: isPresentedInHost, applicationActive: applicationActive,
            windowOnScreen: waitingForWindow || isWindowOnScreen,
            playingAudio: audioPlaying || nowPlayingSession,
            capturingMedia: capturingMedia, pictureInPicture: pictureInPicture,
            awaitingNavigationStart: !navigationAccepted, currentPane: isCurrentPane,
            suspendsInPlace: canSuspendWebProcess, resident: residentDocument,
            keepActive: keepsTabActive, strain: store?.systemStrain ?? .calm,
            visitAge: lastUsed.map { PageActivityPolicy.visitAge(lastUsedAt: $0, budget: budget) }
                ?? .expired)
    }

    /// Rendering script, then animation pause, then suspend. Later steps wait for the
    /// earlier completion, and a missing callback does not leave the page running.
    private func prepareRest(refreshDocument: Bool) {
        let step = OnceFlag()
        let afterScript = { [weak self] in
            guard step.take() else { return }
            guard let self, self.freezeWanted, self.processFreeze == .live else { return }
            self.pauseAnimationsThenFreeze()
        }
        syncRenderingHold(true, refreshDocument: refreshDocument, done: afterScript)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard self != nil else { return }
            afterScript()
        }
    }

    private func pauseAnimationsThenFreeze() {
        let step = OnceFlag()
        let afterPause = { [weak self] in
            guard step.take() else { return }
            guard let self, self.freezeWanted, self.processFreeze == .live else { return }
            let audible = self.audioPlaying || self.nowPlayingSession
            self.syncMediaSuspension(!audible && !self.capturingMedia && !self.pictureInPicture)
            self.scheduleProcessFreeze()
        }
        PageRenderingHold.setAnimationsPaused(true, on: web) {
            Task { @MainActor in afterPause() }
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard self != nil else { return }
            afterPause()
        }
    }

    /// Replay once, and only while this pane is actually on screen. A hidden reload
    /// is inactive again and a large document is killed the same way.
    /// A configured origin is never hidden. If its process still exits, reload it
    /// where it is instead of waiting until the user comes back.
    private func recoverWebProcessIfShowing() {
        guard webProcessDied, !webProcessRecovered, !recoveringWebProcess, !isDisposed else { return }
        let showing = isPresentedInHost && !web.isHidden && NSApp.isActive && isWindowOnScreen
        guard showing || (residentDocument && !web.isHidden) else { return }
        guard canReplayLastRequest else { return }
        webProcessRecovered = true
        automaticReplayInFlight = true
        replayLastRequest()
    }

    private var canReplayLastRequest: Bool {
        ["GET", "HEAD"].contains(replayRequest?.httpMethod?.uppercased() ?? "GET")
    }

    private func replayLastRequest(fromOrigin: Bool = false) {
        guard var request = replayRequest ?? (requestedURL ?? web.url).map({ URLRequest(url: $0) }) else { return }
        if fromOrigin { request.cachePolicy = .reloadIgnoringLocalCacheData }
        if webProcessDied {
            // Only a dead process can skip the normal thaw in load(_:).
            webProcessDied = false
            resetTerminatedProcess()
            recoveringWebProcess = true
        }
        load(request)
        recoveringWebProcess = false
    }

    /// The layer keeps the size it had while hidden. Filling the view frame
    /// while it is hidden does not redraw that layer, so the page shows only
    /// the old strip and the rest of the host is an empty mask. Same for a
    /// preload, a thawed page, and a page that just moved into the host.
    private func pinWebViewToSurface(force: Bool) {
        guard !isDisposed, isPresentedInHost, !surface.isParked, surface.dockedInspector == nil else { return }
        let fitted = NSRect(origin: .zero, size: surface.bounds.size)
        guard fitted.width > 1, fitted.height > 1 else { return }
        if web.frame == fitted, !force { return }
        if web.frame == fitted {
            var shorter = fitted
            shorter.size.height -= 1
            web.frame = shorter
        }
        web.frame = fitted
        (web as? PageWebView)?.scheduleEdgeReveal()
    }

    /// Script, navigation, and snapshots on a suspended page throw. Wake first, then
    /// let the page freeze again once the call has been handed to WebKit.
    func performOnLivePage(_ body: @escaping () -> Void) {
        if processFreeze == .live && resumeWaiters.isEmpty {
            body()
            return
        }
        resumeWaiters.append(body)
        beginThaw()
    }

    /// `callAsyncJavaScript` is a Swift extension and cannot be overridden, so callers wait here.
    /// Resuming the continuation synchronously inside `withCheckedContinuation` traps.
    func waitUntilLive() async {
        if processFreeze != .live || !resumeWaiters.isEmpty {
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                performOnLivePage { cont.resume() }
            }
        }
        notePageScript()
    }

    private func notePageScript() {
        scriptQuietAt = Date().addingTimeInterval(0.5)
        if freezeWanted { scheduleProcessFreeze() }
    }

    /// Suspend only after in-flight script has been delivered. Suspending mid-load
    /// drops the navigation; suspending mid-autofill throws.
    private func scheduleProcessFreeze() {
        freezeTask?.cancel()
        guard freezeWanted, processFreeze == .live, !isDisposed else { return }
        guard canSuspendWebProcess else { return }
        let wait = max(0, scriptQuietAt.timeIntervalSinceNow)
        freezeTask = Task { @MainActor [weak self] in
            if wait > 0 { try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000)) }
            guard let self, !Task.isCancelled, self.freezeWanted, self.processFreeze == .live else { return }
            if self.web.isLoading {
                self.scriptQuietAt = Date().addingTimeInterval(0.4)
                self.scheduleProcessFreeze()
                return
            }
            self.beginFreeze()
        }
    }

    private func beginFreeze() {
        guard freezeWanted, processFreeze == .live, !web.isLoading, !isDisposed else { return }
        processFreeze = .freezing
        // WebKit sets its suspended flag *before* the asynchronous reply. A missing
        // or negative reply does not make the page safe to call. Rendering and media
        // were already paused by prepareRest, so never issue a second pause here.
        let generation = activityGeneration
        suspendWebProcess { [weak self] ok in
            guard let self, generation == self.activityGeneration, self.processFreeze == .freezing else { return }
            if ok { self.processFreeze = .frozen }
        }
    }

    private func finishThaw() {
        processFreeze = .live
        flushResumeWaiters()
        if !freezeWanted, !web.isLoading { scheduleWebsiteAutomation() }
        guard freezeWanted else { return }
        // A script that woke the page may already have scheduled a freeze.
        // Cancel it so animation pause still finishes before suspend.
        freezeTask?.cancel()
        prepareRest(refreshDocument: false)
    }

    private func flushResumeWaiters() {
        let waiters = resumeWaiters
        resumeWaiters.removeAll()
        waiters.forEach { $0() }
    }

    private func beginThaw() {
        freezeTask?.cancel()
        switch processFreeze {
        case .live:
            flushResumeWaiters()
        case .thawing:
            break
        case .freezing, .frozen:
            // Resume also supersedes an unacknowledged suspend. Never run queued
            // scripts or navigation on the assumption that the request failed.
            activityGeneration += 1
            processFreeze = .thawing
            let generation = activityGeneration
            resumeWebProcess { [weak self] _ in
                guard let self, generation == self.activityGeneration else { return }
                self.activityGeneration += 1
                self.finishThaw()
            }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(2))
                guard let self, generation == self.activityGeneration, self.processFreeze == .thawing
                else { return }
                self.activityGeneration += 1
                self.finishThaw()
            }
        }
    }

    private func syncRenderingHold(
        _ hold: Bool, refreshDocument: Bool, done: (@MainActor () -> Void)? = nil
    ) {
        let finish = { done?() }
        guard processFreeze == .live else {
            finish()
            return
        }
        guard hold != renderingHeld || (refreshDocument && hold) else {
            finish()
            return
        }
        renderingHeld = hold
        let flag = hold ? "true" : "false"
        web.evaluateJavaScript("window.__arcReplicaHoldRendering?.(\(flag))") { _, _ in
            Task { @MainActor in finish() }
        }
    }

    private func syncMediaSuspension(_ suspend: Bool) {
        guard processFreeze == .live else { return }
        guard suspend != mediaSuspended else { return }
        var failure: NSString?
        guard ARWebSetMediaSuspended(web, suspend, &failure) else {
            (web as? PageWebView)?.noteIfSuspended(failure)
            return
        }
        mediaSuspended = suspend
    }

    private var canSuspendWebProcess: Bool {
        web.responds(to: NSSelectorFromString("_suspendPage:"))
            && web.responds(to: NSSelectorFromString("_resumePage:"))
    }

    private func suspendWebProcess(_ done: @escaping (Bool) -> Void) {
        invokeFreeze(NSSelectorFromString("_suspendPage:"), done: done)
    }

    private func resumeWebProcess(_ done: @escaping (Bool) -> Void) {
        invokeFreeze(NSSelectorFromString("_resumePage:"), done: done)
    }

    private func invokeFreeze(_ selector: Selector, done: @escaping (Bool) -> Void) {
        guard let method = class_getInstanceMethod(type(of: web), selector) else {
            done(false)
            return
        }
        // WebKit calls this after returning. A non-escaping block traps with SIGTRAP.
        typealias Invoke = @convention(c) (
            AnyObject, Selector, @escaping @convention(block) (Bool) -> Void
        ) -> Void
        let invoke = unsafeBitCast(method_getImplementation(method), to: Invoke.self)
        let callback: @convention(block) (Bool) -> Void = { ok in done(ok) }
        invoke(web, selector, callback)
    }

    private var isPresentedInHost: Bool {
        var view: NSView? = surface
        while let current = view {
            if current is WebPageHost { return true }
            view = current.superview
        }
        return false
    }

    var isWindowOnScreen: Bool {
        guard let window = web.window else { return false }
        if window.isMiniaturized { return false }
        // The key window is the one the user is using, even if occlusion has not been
        // reported yet. A non-key window that is fully covered does stop.
        if window.isKeyWindow || !window.isVisible { return true }
        return window.occlusionState.contains(.visible)
    }

    private var nowPlayingSession: Bool { flag(forKey: "_hasActiveNowPlayingSession") }
    private var pictureInPicture: Bool { flag(forKey: "_isPictureInPictureActive") }
    private var capturingMedia: Bool {
        integer(forKey: "_mediaCaptureState") != 0 || integer(forKey: "_displayCaptureState") != 0
            || integer(forKey: "_systemAudioCaptureState") != 0
    }

    private func flag(forKey key: String) -> Bool {
        guard web.responds(to: NSSelectorFromString(key)) else { return false }
        if let value = web.value(forKey: key) as? Bool { return value }
        return (web.value(forKey: key) as? NSNumber)?.boolValue ?? false
    }

    private func integer(forKey key: String) -> Int {
        guard web.responds(to: NSSelectorFromString(key)) else { return 0 }
        if let value = web.value(forKey: key) as? Int { return value }
        return (web.value(forKey: key) as? NSNumber)?.intValue ?? 0
    }

    /// Draws only the rectangle that is actually inside a clip. A layer parked outside
    /// the window, or a pane mostly covered by its neighbor, stops feeding the GPU.
    private func clipWebViewToVisibleRect() {
        let selector = NSSelectorFromString("_setClipsToVisibleRect:")
        guard let method = class_getInstanceMethod(type(of: web), selector),
            let argument = method_copyArgumentType(method, 2)
        else { return }
        defer { free(argument) }
        let encoding = String(cString: argument)
        guard encoding == "B" || encoding == "c" else { return }
        typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Void
        let set = unsafeBitCast(method_getImplementation(method), to: Setter.self)
        set(web, selector, true)
    }

    override func load(_ request: URLRequest) {
        guard !isDisposed, let url = request.url else { return }
        if !recoveringWebProcess {
            webProcessDied = false
            webProcessRecovered = false
            automaticReplayInFlight = false
        }
        // Local `arc://` pages and the loopback fixture need no public network, so they
        // still render when diagnostic runs disable everything else.
        let internalDestination = ArcInternalScheme.destination(for: url)
        let host = url.host?.lowercased()
        let loopback = host == "localhost" || host == "127.0.0.1" || host == "::1"
        if ProcessInfo.processInfo.environment["ARC_REPLICA_DISABLE_NETWORK"] == "1",
            internalDestination == nil, !loopback
        {
            // This diagnostic request will never receive a navigation callback.
            store?.preloadFailed(self)
            return
        }
        requestedURL = url
        replayRequest = request
        websiteClickMayNavigate = false
        switchWebsiteStore(for: url)
        afterPreparingRules { [weak self] in
            self?.navigate(to: url, request: request, internalDestination: internalDestination)
        }
    }

    private func afterPreparingRules(_ navigate: @escaping () -> Void) {
        loadGeneration &+= 1
        let generation = loadGeneration
        guard let store else { return }
        store.contentRules.prepare(self) { [weak self] ready in
            if ready, self?.loadGeneration == generation { navigate() }
        }
    }

    private func navigate(
        to url: URL, request: URLRequest, internalDestination: ArcInternalScheme.Destination?
    ) {
        failure = nil
        // A parked view may already be hidden or suspended. WebKit drops a load it cannot see,
        // and a suspended page throws if load runs first.
        navigationAccepted = false
        freezeWanted = false
        performOnLivePage { [weak self] in
            guard let self else { return }
            if self.web.isHidden { self.web.isHidden = false }
            self.navigateNow(
                to: url, request: request, internalDestination: internalDestination)
        }
    }

    private func navigateNow(
        to url: URL, request: URLRequest, internalDestination: ArcInternalScheme.Destination?
    ) {
        let missedWindow = web.window == nil
        if url.isFileURL {
            allowedFileDirectory =
                url.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL
            web.loadFileURL(url, allowingReadAccessTo: allowedFileDirectory!)
            noteLoadMissedWindow(missedWindow)
            return
        }
        allowedFileDirectory = nil
        // `arc://` has no server; render the page locally. The address stays the base URL so the
        // location field keeps showing what was asked for rather than an internal marker.
        if let destination = internalDestination {
            if isCurrentPane, let library = LibraryPage(destination), destination != .settings {
                store?.library = library
            }
            web.loadHTMLString(
                ArcInternalPage.html(destination),
                baseURL: URL(string: ArcInternalScheme.address(for: destination)))
            noteLoadMissedWindow(missedWindow)
            return
        }
        // WebKit supplies the link's referrer policy. The destination's data store supplies its cookies.
        var request = request
        request.setValue(nil, forHTTPHeaderField: "Cookie")
        if let profile = store?.state.profiles.first(where: { $0.id == profileID }),
            let languages = profile.preferredLanguages, !languages.isEmpty
        {
            request.setValue(languages, forHTTPHeaderField: "Accept-Language")
        }
        web.load(request)
        noteLoadMissedWindow(missedWindow)
    }

    /// Called after the view is in the page host, including when it was already a subview.
    func notePagePresented() {
        applyPageActivity(applicationActive: NSApp.isActive)
        // The layer keeps whatever size it had while parked off-screen. Pinning
        // after the view is back in the host commits the full height. A page that
        // was never hidden still needs this, or the lower half stays the old strip.
        pinWebViewToSurface(force: true)
        resumeLoadIfWindowAppeared()
    }

    private func noteLoadMissedWindow(_ missedWindow: Bool) {
        // A synchronous start already cleared the flag from `didStart`.
        loadMissedWindow = missedWindow && !navigationAccepted
    }

    /// WebKit drops a load issued before the view joins a window. Retry once it has.
    private func resumeLoadIfWindowAppeared() {
        guard loadMissedWindow, !navigationAccepted, web.window != nil, !isDisposed else { return }
        loadMissedWindow = false
        if let replayRequest {
            load(replayRequest)
        } else if let requestedURL {
            load(URLRequest(url: requestedURL))
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard webView === web, !isDisposed else { return }
        store?.pageFind.documentChanged(self)
        loadMissedWindow = false
        // A submit button can reload its own URL. Consume that navigation without replaying the submit.
        store?.cancelWebsiteRecording(on: self)
        resetWebsiteAutomation(keeping: websiteClickMayNavigate ? scheduledAutomationAddress : nil)
        pageIcons.cancel()
        if !privateSession && isolatedSpace == nil {
            pendingCookieNavigation = navigation
            store?.cookieNavigation(profileID, tab: id, waitingFor: nextMainURL ?? webView.url)
        }
        nextMainURL = nil
        failure = nil
        pageUsesStrictDynamic = false
        boostInstalled = false
        invalidateCredentialTarget()
        navigationAccepted = true
        applyPageActivity(applicationActive: NSApp.isActive)
    }
    private func invalidateCredentialTarget() {
        navigationGeneration &+= 1
        credentialDocument = nil
        if store?.credentialPicker?.target.page === self { store?.credentialPicker = nil }
        autoFillTask?.cancel()
        autoFillTask = nil
    }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        guard webView === web, !isDisposed else { return }
        // The committed address may have entered or left the keep-open list.
        applyPageActivity(applicationActive: NSApp.isActive)
        if !transient, openerTabID != nil, webView.url?.scheme?.lowercased() != "about" {
            let popup = self
            DispatchQueue.main.async { [weak popup] in
                guard let popup else { return }
                popup.store?.revealPopup(popup)
            }
        }
        needsOriginReload = false
        if pageUsesStrictDynamic {
            let generation = navigationGeneration
            performOnLivePage { [weak self] in
                guard let self, generation == self.navigationGeneration else { return }
                invokeWebScript(
                    on: self.web,
                    "window.__arcNoteStrictDynamic && window.__arcNoteStrictDynamic()",
                    contentWorld: .page
                ) { _ in }
            }
        }
        finishCookieNavigation(navigation)
        navigationAccepted = true
        applyPageActivity(applicationActive: NSApp.isActive, refreshDocument: true)
        let generation = navigationGeneration
        performOnLivePage { [weak self] in
            guard let self else { return }
            self.notePageScript()
            invokeWebScript(on: self.web, "return window.arcCredentialDocument", contentWorld: .defaultClient) {
                [weak self] token in
                guard let self, generation == self.navigationGeneration else { return }
                self.credentialDocument = token as? String
            }
        }
    }
    /// `_isPlayingAudio` is the only runtime signal that survives across pages and fires through KVO;
    /// the public `requestMediaPlaybackState` covers the same question but needs polling. The
    /// selector is private, so it cannot appear as a Swift key path; observe the string key instead.
    private func observeAudio() {
        guard web.responds(to: NSSelectorFromString("_isPlayingAudio")), !observingAudio else {
            return
        }
        observingAudio = true
        web.addObserver(self, forKeyPath: Self.audioKeyPath, options: [.new], context: nil)
        refreshAudioPlaying()
    }
    private func stopObservingAudio() {
        guard observingAudio else { return }
        observingAudio = false
        web.removeObserver(self, forKeyPath: Self.audioKeyPath)
    }
    /// Asks WebKit once after navigation so a fresh document starts with a truthful indicator.
    func refreshAudioPlaying() {
        guard web.responds(to: NSSelectorFromString("_isPlayingAudio")) else { return }
        audioPlaying = (web.value(forKey: Self.audioKeyPath) as? Bool) ?? false
    }
    override func observeValue(
        forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        guard keyPath == Self.audioKeyPath else {
            super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
            return
        }
        // KVO delivers on the main thread for WKWebView; the store only reads this for drawing.
        audioPlaying = (change?[.newKey] as? Bool) ?? false
    }
    override func applyMute() {
        guard !isDisposed else { return }
        // Page-level mute covers WebAudio and media the site adds later without a DOM flag.
        let selector = NSSelectorFromString("_setPageMuted:")
        if let method = class_getInstanceMethod(type(of: web), selector),
            let argument = method_copyArgumentType(method, 2)
        {
            defer { free(argument) }
            if String(cString: argument) == "Q" {
                typealias SetMuted = @convention(c) (WKWebView, Selector, UInt64) -> Void
                let setMuted = unsafeBitCast(method_getImplementation(method), to: SetMuted.self)
                setMuted(web, selector, muted ? 1 : 0)
            }
        }
        // Mirror onto the elements so the state is observable and survives without the private bit.
        let flag = muted ? "true" : "false"
        web.evaluateJavaScript("window.__arcReplicaSetMuted?.(\(flag))") { _, _ in }
    }
    override func applyVolume() {
        guard !isDisposed else { return }
        let value = min(1, max(0, mediaVolume))
        web.evaluateJavaScript("window.__arcReplicaSetVolume?.(\(value))") { _, _ in }
    }
    private func syncMuted() {
        guard let tab = store?.tab(id), !transient else { return }
        if muted != tab.isMuted { muted = tab.isMuted } else if muted { applyMute() }
        if mediaVolume != tab.playbackVolume {
            mediaVolume = tab.playbackVolume
        } else if mediaVolume < 1 {
            applyVolume()
        }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === web, !isDisposed else { return }
        notePageScript()
        if !privateSession && isolatedSpace == nil {
            store?.refreshLoginCookies(profileID: profileID, pageURL: webView.url)
        }
        applyBoost()
        syncMuted()
        refreshAudioPlaying()
        webProcessDied = false
        // A successful replay must not give a repeatedly crashing document another retry.
        if !transient { store?.update(self, finished: true, recovered: automaticReplayInFlight) }
        automaticReplayInFlight = false
        onFinish?()
        restorePageFocus()
        scheduleAutoFill()
        scheduleWebsiteAutomation()
        notePageScript()
        applyPageActivity(applicationActive: NSApp.isActive)
    }
    override func restorePageFocus() {
        guard !isDisposed, let window = web.window, window.isKeyWindow,
            !web.isHiddenOrHasHiddenAncestor, web.superview?.superview is WebPageHost,
            store?.palette == nil,
            !(window.firstResponder is NSTextView), Self.focused(in: window, includingInspector: true) == nil
        else { return }
        window.makeFirstResponder(web)
    }
    static func focused(in window: NSWindow, includingInspector: Bool = false) -> WebController? {
        var responder = window.firstResponder
        while let view = responder as? NSView {
            if let web = view as? WKWebView {
                if let page = web.navigationDelegate as? WebController { return page }
                // WebKit docks the inspector's web view alongside the page it is inspecting.
                guard includingInspector, let surface = web.superview as? PageSurfaceView,
                    surface.dockedInspector === web,
                    let page = surface.subviews.first(where: { $0 is PageWebView }) as? PageWebView
                else { return nil }
                return page.navigationDelegate as? WebController
            }
            responder = view.superview
        }
        return nil
    }
    func webView(
        _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error
    ) {
        guard webView === web, !isDisposed else { return }
        finishCookieNavigation(navigation)
        navigationAccepted = true
        failed(error)
        applyPageActivity(applicationActive: NSApp.isActive)
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard webView === web, !isDisposed else { return }
        navigationAccepted = true
        failed(error)
        applyPageActivity(applicationActive: NSApp.isActive)
    }
    func failed(_ error: Error) {
        guard !isDisposed, !WebKitBrowserEngine.isNavigationCancellation(error) else { return }
        automaticReplayInFlight = false
        failure = error.localizedDescription
        onFailure?(error)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard webView === web, !isDisposed else { return }
        finishCookieNavigation()
        webProcessDied = true
        failure = "网页进程已停止，点击重新载入恢复。"
        resetTerminatedProcess()
        applyPageActivity(applicationActive: NSApp.isActive)
    }

    private func resetTerminatedProcess() {
        // A freeze callback will not arrive. Leave the state live so the replay can start.
        freezeTask?.cancel()
        freezeWanted = false
        if processFreeze != .live {
            activityGeneration += 1
            processFreeze = .live
            flushResumeWaiters()
        }
    }

    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard webView === web, !isDisposed else {
            decisionHandler(.cancel)
            return
        }
        guard let url = action.request.url, !url.absoluteString.isEmpty else {
            // window.open() can request a new browsing context before it has an address.
            decisionHandler(action.targetFrame == nil ? .allow : .cancel)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""
        let policy: WKNavigationActionPolicy = action.shouldPerformDownload ? .download : .allow
        if scheme == "file" {
            let target = url.resolvingSymlinksInPath().standardizedFileURL.pathComponents
            let base = allowedFileDirectory?.pathComponents ?? []
            decisionHandler(!base.isEmpty && target.starts(with: base) ? policy : .cancel)
            return
        }
        // Links between local `arc://` pages stay in this tab and reload through `load`, which
        // renders the destination locally instead of asking the web for it.
        if scheme == "arc" {
            decisionHandler(.cancel)
            if ArcInternalScheme.destination(for: url) != nil { load(url.absoluteString) }
            return
        }
        let networkLink = scheme == "https" || scheme == "http"
        guard
            networkLink || scheme == "about" || scheme == "blob"
                || (scheme == "data" && action.shouldPerformDownload)
        else {
            // Website-to-application launches require a real user gesture and a visible native confirmation.
            if action.navigationType == .linkActivated && ["mailto", "tel"].contains(scheme) {
                let alert = NSAlert()
                alert.messageText = "用系统应用打开链接？"
                alert.informativeText = url.absoluteString
                alert.addButton(withTitle: "打开")
                alert.addButton(withTitle: "取消")
                if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(url) }
            } else if action.navigationType == .linkActivated, action.targetFrame?.isMainFrame != false {
                store?.message = "无法打开此网页提供的“\(scheme):”链接。请向原网页获取可访问的网址或重新生成下载链接。"
            }
            decisionHandler(.cancel)
            return
        }
        if networkLink, !action.shouldPerformDownload, action.navigationType == .linkActivated,
            action.targetFrame?.isMainFrame != false,
            openLittleArcLink(action.request, modifiers: action.modifierFlags)
        {
            decisionHandler(.cancel)
            return
        }
        if networkLink, !action.shouldPerformDownload, !transient, action.navigationType == .linkActivated,
            action.targetFrame?.isMainFrame != false
        {
            let isPinned = store?.tab(id)?.location != .today
            let peekRequested =
                action.modifierFlags.contains(.shift) || (isPinned && url.host != webView.url?.host)
            if peekRequested {
                store?.showPeek(action.request, profileID: profileID, websiteSpace: websiteSpace)
                decisionHandler(.cancel)
                return
            }
            if action.modifierFlags.contains(.command) {
                _ = openPopup(for: action)
                decisionHandler(.cancel)
                return
            }
        }
        if action.targetFrame?.isMainFrame == true {
            if action.navigationType == .linkActivated || action.navigationType == .backForward
                || action.navigationType == .formSubmitted
            {
                webProcessRecovered = false
                automaticReplayInFlight = false
            }
            let fromOrigin = originReloadRequested
            originReloadRequested = false
            let destination = destinationSpace(for: url)
            if destination != isolatedSpace {
                var request = action.request
                request.setValue(nil, forHTTPHeaderField: "Cookie")
                request.httpShouldHandleCookies = true
                guard request.httpMethod == nil || request.httpMethod == "GET" || request.httpMethod == "HEAD"
                else {
                    decisionHandler(.cancel)
                    failed(
                        NSError(
                            domain: NSURLErrorDomain, code: NSURLErrorCannotLoadFromNetwork,
                            userInfo: [NSLocalizedDescriptionKey: "表单不能跨越此站点的 Cookie 隔离边界，请先在当前 Space 打开目标页。"]
                        ))
                    return
                }
                let switched = switchWebsiteStore(for: url)
                decisionHandler(.cancel)
                guard switched else { return }
                requestedURL = url
                replayRequest = request
                afterPreparingRules { [weak self] in
                    guard let self else { return }
                    if action.shouldPerformDownload {
                        web.startDownload(using: request) { [weak self] in self?.retainDownload($0) }
                    } else {
                        web.load(request)
                    }
                }
                return
            }
            // A site's retry button (location.reload) and the toolbar both pass through this policy.
            // Refresh the whole module graph only on a requested reload of the failed document.
            if needsOriginReload, !fromOrigin, networkLink, action.navigationType == .reload,
                action.request.httpMethod == "GET", !action.shouldPerformDownload
            {
                decisionHandler(.cancel)
                reload(fromOrigin: true)
                return
            }
            requestedURL = url
            replayRequest = action.request
            nextMainURL = url
        }
        if action.targetFrame?.isMainFrame == true, let store {
            store.contentRules.prepare(self) { ready in decisionHandler(ready ? policy : .cancel) }
        } else {
            decisionHandler(policy)
        }
    }
    func webView(
        _ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        guard webView === web, !isDisposed else {
            decisionHandler(.cancel)
            return
        }
        if response.isForMainFrame, let http = response.response as? HTTPURLResponse {
            let policy = http.value(forHTTPHeaderField: "Content-Security-Policy") ?? ""
            pageUsesStrictDynamic =
                policy.range(of: "'strict-dynamic'", options: .caseInsensitive) != nil
                || policy.range(of: "\"strict-dynamic\"", options: .caseInsensitive) != nil
        }
        let disposition = (response.response as? HTTPURLResponse)?.value(
            forHTTPHeaderField: "Content-Disposition")
        let kind = disposition?.components(separatedBy: ";").first?.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let download = !response.canShowMIMEType || kind?.caseInsensitiveCompare("attachment") == .orderedSame
        if response.isForMainFrame && download { finishCookieNavigation() }
        decisionHandler(download ? .download : .allow)
    }
    func webView(
        _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction, windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard webView === web, !isDisposed else { return nil }
        return openPopup(for: action, configuration: configuration)
    }

    /// Explicit ⌥⌘-click wins over a pinned page's automatic Peek and the ordinary ⌘-click.
    func openLittleArcLink(_ request: URLRequest, modifiers: NSEvent.ModifierFlags) -> Bool {
        let flags = modifiers.intersection([.command, .option, .control, .shift])
        guard !privateSession, !isDisposed, let store,
            (flags == .command && openWindowChild != nil)
                || (flags == [.command, .option] && store.state.usesLittleArcModifierClick),
            !store.isShuttingDown, !store.isApplyingConfiguration, let open = store.openInLittleArc,
            let space = websiteSpace, store.state.spaces.contains(where: { $0.id == space && $0.profileID == profileID }),
            let url = request.url, ["https", "http"].contains(url.scheme?.lowercased()),
            request.httpMethod == nil || request.httpMethod == "GET"
        else { return false }
        open(request, profileID, space)
        return true
    }

    private func openPopup(for action: WKNavigationAction, configuration: WKWebViewConfiguration? = nil)
        -> WKWebView?
    {
        let child: WebController?
        if privateSession {
            guard let configuration, !configuration.websiteDataStore.isPersistent,
                configuration.websiteDataStore === profileDataStore
            else { return nil }
            child = openWindowChild?(configuration)
        } else {
            let url =
                action.request.url.flatMap { $0.absoluteString.isEmpty ? nil : $0 } ?? URL(
                    string: "about:blank")!
            let scheme = url.scheme?.lowercased()
            if scheme == "arc" {
                store?.open(url.absoluteString, profileID: profileID, websiteSpace: websiteSpace)
                return nil
            }
            guard ["http", "https", "about", "blob"].contains(scheme) else { return nil }
            let routeLink = action.navigationType == .linkActivated && (scheme == "http" || scheme == "https")
            if routeLink, !action.shouldPerformDownload,
                openLittleArcLink(action.request, modifiers: action.modifierFlags) { return nil }
            if let openWindowChild, let configuration {
                child = openWindowChild(configuration)
            } else {
                child = store?.openPopup(url, from: self, configuration: configuration, routeLink: routeLink)
            }
        }
        child?.openerTabID = id
        // WebKit drives related windows. For a Command-click we drive the new tab with the same request.
        if configuration == nil { child?.load(action.request) }
        return child?.web
    }
    func webViewDidClose(_ webView: WKWebView) {
        guard web === webView, !isDisposed else { return }
        closePopup()
    }

    private func closePopup(discardingEmptyTab: Bool = false) {
        if privateSession {
            web.window?.close()
        } else if let closeLittleChild {
            closeLittleChild(discardingEmptyTab)
        } else if let openerTabID, let store {
            store.change { state in
                let returnToOpener = state.selectedTab?.id == id && state.tab(openerTabID)?.suspended == false
                if discardingEmptyTab {
                    guard state.tab(id)?.location == .today else { return }
                    state.remove(id)
                } else {
                    state.close(id)
                }
                if returnToOpener { state.select(openerTabID) }
            }
        }
    }

    func installContentRules(_ list: WKContentRuleList) {
        guard !isDisposed else { return }
        if installedRuleList === list { return }
        if let installedRuleList {
            web.configuration.userContentController.remove(installedRuleList)
        }
        web.configuration.userContentController.add(list)
        installedRuleList = list
    }

    func removeContentRules() {
        guard let installedRuleList else { return }
        web.configuration.userContentController.remove(installedRuleList)
        self.installedRuleList = nil
    }

    func takeSnapshot(_ completion: @escaping (NSImage?) -> Void) {
        let configuration = WKSnapshotConfiguration()
        configuration.afterScreenUpdates = true
        var finished = false
        func finish(_ image: NSImage?) {
            guard !finished else { return }
            finished = true
            completion(image)
        }
        performOnLivePage { [weak self] in
            guard let self else {
                finish(nil)
                return
            }
            self.notePageScript()
            self.web.takeSnapshot(with: configuration) { image, _ in finish(image) }
        }
        // WebKit sometimes never calls the snapshot handler. Do not leave the caller waiting.
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { finish(nil) }
    }

    override func applyBoost() {
        guard !isDisposed, let host = web.url?.host?.lowercased() else { return }
        let boost = store?.state.boosts.first(where: { $0.host == host && $0.enabled })
        let css = boost?.css ?? ""
        let javascript = boost?.javascript ?? ""
        guard boostInstalled || !css.isEmpty || !javascript.isEmpty else { return }
        boostInstalled = true
        // A suspended page throws from callAsyncJavaScript. Wake first, then apply.
        performOnLivePage { [weak self] in
            guard let self, !self.isDisposed else { return }
            self.notePageScript()
            // Pass CSS as a JS argument; textContent never parses it as HTML or executable JS.
            @MainActor func run(_ source: String, _ arguments: [String: Any], _ failure: String) {
                var thrown: NSString?
                let started = ARCallAsyncJavaScript(self.web, source, arguments, .defaultClient, { [weak self] _, error in
                    if let error { self?.store?.message = "\(failure)\(error.localizedDescription)" }
                }, &thrown)
                if started == false, (thrown as String?)?.localizedCaseInsensitiveContains("suspended") == true {
                    (self.web as? PageWebView)?.noteSuspended?()
                }
            }
            run(
                """
                let style = document.getElementById('arc-replica-boost');
                if (!style) { style = document.createElement('style'); style.id = 'arc-replica-boost'; (document.head || document.documentElement).append(style); }
                style.textContent = css;
                """, ["css": css], "Boost 应用失败：")
            if !javascript.isEmpty {
                run(
                    "if (typeof js === 'string' && js.length) { const run = new Function(js); run(); }",
                    ["js": javascript], "Boost 脚本失败：")
            }
        }
    }
    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        retainDownload(download)
    }
    func webView(
        _ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload
    ) {
        retainDownload(download)
        // A popup or Peek whose first main response became a download has no document to display.
        if webView === web, navigationResponse.isForMainFrame,
            webView.backForwardList.currentItem == nil
        {
            if let store, store.peek?.id == id {
                store.peek = nil
            } else if openerTabID != nil {
                closePopup(discardingEmptyTab: true)
            }
        }
    }
    private func retainDownload(_ download: WKDownload) {
        if let store {
            store.downloadCoordinator.adopt(
                download, profileID: profileID, isolatedSpace: isolatedSpace, privateSession: privateSession)
        } else {
            download.cancel { _ in }
        }
    }
    func webView(
        _ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = frame.securityOrigin.host
        alert.informativeText = String(message.prefix(2000))
        alert.runModal()
        completionHandler()
    }
    func webView(
        _ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = frame.securityOrigin.host
        alert.informativeText = String(message.prefix(2000))
        alert.addButton(withTitle: "确定")
        alert.addButton(withTitle: "取消")
        completionHandler(alert.runModal() == .alertFirstButtonReturn)
    }
}

// WKUserContentController retains each handler, so all page messages share a weak forwarder.
private final class WebPageMessageProxy: NSObject, WKScriptMessageHandler {
    weak var controller: WebController?

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        self.controller?.receive(message)
    }
}

import ArcReplicaCore
import Foundation
import WebKit

/// 「资源缓存」的 WebKit 一侧。命中规则的页面 `fetch` 先问这里: 缓存里有未过期的条目就直接
/// 返回, 不经过网络; 没有时交给 WebKit 请求, 成功后把正文存下来。脚本、样式表、图片这类由
/// 标签发起的请求不经过页面脚本, 仍由 WebKit 自己的磁盘缓存负责。
///
/// 缓存目录由所有 Profile、Space 和隐私窗口共用; 一条规则的命中与否、有效期和「只允许同源
/// 读取」都在这里再判断一次, 不依赖页面脚本。
@MainActor final class StaticResourceCache: ObservableObject {
    struct Statistics: Equatable {
        var entries = 0
        var bytes = 0
        static let empty = Statistics()
    }

    static let handlerName = "arcStaticCache"

    /// 当前规则; 规则为空时页面脚本原样调用 WebKit 的 `fetch`。
    private(set) var rules: [StaticResourceCacheRule] = []
    @Published private(set) var statistics = Statistics.empty

    private let directory: URL
    private let queue = DispatchQueue(label: "com.arc.replica.static-resource-cache", qos: .utility)
    // 打开磁盘目录在后台进行; 打开之前的请求按未命中处理。
    private var store: StaticResourceStore?

    nonisolated static let defaultDirectory: URL = {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let bundle = Bundle.main.bundleIdentifier ?? "ArcReplica"
        return caches.appendingPathComponent(bundle, isDirectory: true)
            .appendingPathComponent("StaticResourceCache", isDirectory: true)
    }()

    init(directory: URL = StaticResourceCache.defaultDirectory) {
        self.directory = directory
        open()
    }

    private func open() {
        queue.async { [directory] in
            let store = try? StaticResourceStore(directory: directory)
            DispatchQueue.main.async { self.store = store; self.refreshStatistics() }
        }
    }

    func update(rules: [StaticResourceCacheRule]) { self.rules = rules }

    /// 给新网页装上消息入口和启动脚本。没有规则时脚本也会装上, 之后新增规则才能立即生效。
    func install(on configuration: WKWebViewConfiguration) {
        let proxy = StaticResourceCacheMessageProxy()
        proxy.owner = self
        configuration.userContentController.addScriptMessageHandler(proxy, contentWorld: .page, name: Self.handlerName)
        let script = WKUserScript(
            source: Self.javaScript(rules: rules), injectionTime: .atDocumentStart, forMainFrameOnly: false)
        configuration.userContentController.addUserScript(script)
    }

    /// 把规则送到已经打开的页面; 页面里已有脚本时只替换规则表, 不重复包装 `fetch`。
    func rulesScript() -> String { Self.javaScript(rules: rules) }

    func removeAll() {
        queue.async { [store] in
            try? store?.removeAll()
            DispatchQueue.main.async { self.refreshStatistics() }
        }
    }

    func flush() {
        queue.async { [store] in store?.flush() }
    }

    /// 重新读取占用; 设置页打开时和写入后调用。
    func refreshStatistics() {
        queue.async { [store] in
            let next = store.map { Statistics(entries: $0.count, bytes: $0.byteCount) } ?? .empty
            DispatchQueue.main.async { self.statistics = next }
        }
    }

    /// 页面脚本发来的 `get` / `has` / `put`。磁盘读写放在后台队列, 结果回主线程。
    func receive(_ message: WKScriptMessage, reply: @escaping @MainActor @Sendable (Any?, String?) -> Void) {
        let fields = message.body as? [String: Any]
        guard let operation = fields?["op"] as? String, let raw = fields?["url"] as? String,
            let url = URL(string: raw), let rule = rules.staticResourceCacheRule(for: url),
            Self.isSameOrigin(message.frameInfo.securityOrigin, url: url)
        else {
            reply(false, nil)
            return
        }
        let store = store
        let maxAge = rule.maxAge
        queue.async {
            switch operation {
            case "get":
                guard let record = store?.record(for: url, maxAge: maxAge) else {
                    DispatchQueue.main.async { reply(false, nil) }
                    return
                }
                let hit: [String: Any] = [
                    "status": record.status, "headers": record.headers,
                    "body": record.data.base64EncodedString(),
                ]
                DispatchQueue.main.async { reply(hit, nil) }
            case "has":
                let fresh = store?.hasFreshEntry(for: url, maxAge: maxAge) == true
                DispatchQueue.main.async { reply(fresh, nil) }
            case "put":
                Self.save(fields, url: url, into: store)
                DispatchQueue.main.async { self.refreshStatistics(); reply(false, nil) }
            default:
                DispatchQueue.main.async { reply(false, nil) }
            }
        }
    }

    nonisolated private static func save(_ fields: [String: Any]?, url: URL, into store: StaticResourceStore?) {
        guard let store, let status = fields?["status"] as? Int, let headers = fields?["headers"] as? [String: String],
            let body = fields?["body"] as? String, let data = Data(base64Encoded: body),
            data.count <= StaticResourceStore.maximumBodyBytes
        else { return }
        // 页面拿到的是已解压的正文, 不能把编码和长度原样存回去。
        var stored = headers
        for name in ["content-encoding", "content-length", "transfer-encoding", "set-cookie"] {
            stored.keys.filter { $0.caseInsensitiveCompare(name) == .orderedSame }.forEach { stored[$0] = nil }
        }
        try? store.save(url: url, status: status, headers: stored, data: data)
    }

    /// 只向与资源同源的页面提供内容, 跨域读取仍受浏览器的同源策略约束。
    static func isSameOrigin(_ origin: WKSecurityOrigin, url: URL) -> Bool {
        let scheme = url.scheme?.lowercased() ?? ""
        let port = url.port ?? (scheme == "https" ? 443 : 80)
        return origin.protocol.lowercased() == scheme && origin.host.lowercased() == (url.host ?? "").lowercased()
            && origin.port == port
    }

    /// 规则表以 JSON 嵌入; 脚本只接管与当前页面同源、命中规则的无正文 GET 请求。
    static func javaScript(rules: [StaticResourceCacheRule]) -> String {
        let table = (try? JSONEncoder().encode(rules.map(\.urlPrefix))).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return """
        (() => {
              if (window.__arcStaticCache) { window.__arcStaticCache.setRules(\(table)); return; }
              const handler = window.webkit?.messageHandlers?.\(handlerName);
              const nativeFetch = window.fetch;
              if (!handler || typeof nativeFetch !== 'function' || typeof Response !== 'function') return;
              let rules = \(table);
              const MAX_STORE_BYTES = \(StaticResourceStore.maximumBodyBytes);
              const STORABLE = /javascript|ecmascript|json|wasm|xml|octet-stream|^text\\/|^image\\/|^font\\//;
              const ruleFor = (url) => {
                let best = null;
                for (const rule of rules) {
                  if (url.startsWith(rule) && (!best || rule.length > best.length)) best = rule;
                }
                return best;
              };
              const decode = (base64) => {
                const binary = atob(base64);
                const bytes = new Uint8Array(binary.length);
                for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
                return bytes;
              };
              const base64Of = (blob) => new Promise((resolve, reject) => {
                const reader = new FileReader();
                reader.onload = () => resolve(String(reader.result).split(',')[1] || '');
                reader.onerror = () => reject(reader.error);
                reader.readAsDataURL(blob);
              });
              const fromCache = (url, hit) => {
                const response = new Response(decode(hit.body), { status: hit.status, headers: new Headers(hit.headers) });
                try {
                  Object.defineProperty(response, 'url', { value: url });
                  Object.defineProperty(response, 'type', { value: 'basic' });
                } catch (error) {}
                return response;
              };
              const storeLater = (url, response) => {
                const type = response.headers.get('content-type') || '';
                if (!response.ok || response.redirected || !STORABLE.test(type)) return;
                if (Number(response.headers.get('content-length')) > MAX_STORE_BYTES) return;
                const copy = response.clone();
                const headers = {};
                response.headers.forEach((value, key) => { headers[key] = value; });
                handler.postMessage({ op: 'has', url }).then((fresh) => {
                  if (fresh) return undefined;
                  return copy.blob().then(base64Of).then((body) => {
                    if (copy.size > MAX_STORE_BYTES) return undefined;
                    return handler.postMessage({ op: 'put', url, status: response.status, headers, body });
                  });
                }).catch(() => {});
              };
              const storeAfter = (url, request) =>
                request.then((response) => { storeLater(url, response); return response; });
              const passthrough = (input, init) => nativeFetch(input, init);
              window.fetch = (input, init) => {
                let target;
                try {
                  const isRequest = typeof Request === 'function' && input instanceof Request;
                  target = new URL(isRequest ? input.url : String(input), location.href);
                  // 只接管同源请求, 不改变跨域读取的限制。
                  if (target.origin !== location.origin || !ruleFor(target.href)) return passthrough(input, init);
                  const method = (init && init.method) || (isRequest && input.method) || 'GET';
                  const cache = (init && init.cache) || (isRequest && input.cache) || 'default';
                  if (String(method).toUpperCase() !== 'GET' || (init && init.body != null)
                    || (isRequest && input.body != null)) {
                    return passthrough(input, init);
                  }
                  // 明确要求重新下载或只读缓存的请求交给 WebKit, 结果照常写回缓存。
                  if (cache === 'reload' || cache === 'no-store' || cache === 'only-if-cached') {
                    return storeAfter(target.href, nativeFetch(input, init));
                  }
                } catch (error) {
                  return passthrough(input, init);
                }
                const url = target.href;
                return new Promise((resolve, reject) => {
                  handler.postMessage({ op: 'get', url }).then((hit) => {
                    if (hit && hit.body) { resolve(fromCache(url, hit)); return; }
                    resolve(storeAfter(url, nativeFetch(input, init)));
                  }, () => { resolve(storeAfter(url, nativeFetch(input, init))); });
                });
              };
              window.__arcStaticCache = { setRules: (next) => { rules = Array.isArray(next) ? next : []; } };
            })();
        """
    }
}

/// `WKUserContentController` 会持有消息入口, 所以用弱引用指回共享的缓存对象。
private final class StaticResourceCacheMessageProxy: NSObject, WKScriptMessageHandlerWithReply {
    weak var owner: StaticResourceCache?

    func userContentController(
        _ userContentController: WKUserContentController, didReceive message: WKScriptMessage,
        replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void
    ) {
        owner?.receive(message, reply: replyHandler)
    }
}

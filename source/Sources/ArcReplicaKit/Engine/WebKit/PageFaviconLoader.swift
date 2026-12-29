import ArcReplicaCore
import WebKit

/// WebKit resolves link URLs, applies the page's network policies and supplies /favicon.ico
/// for pages without a declared icon. Its icon delegate is SPI on the supported macOS versions.
@MainActor final class PageFaviconLoader: NSObject {
    typealias ImageReply = @convention(block) (NSData?) -> Void
    private enum Priority: Int {
        case declared, alternate, implicit, touch
    }
    private struct Candidate {
        let priority: Priority
        let media: String?
        let decide: (ImageReply?) -> Void
    }

    private weak var page: WebController?
    private var pending: [Candidate] = []
    private var loading: Task<Void, Never>?
    private var accepted: Priority?

    func attach(to page: WebController) {
        let setter = NSSelectorFromString("_setIconLoadingDelegate:")
        guard !page.transient, !page.privateSession, page.web.responds(to: setter),
            ProcessInfo.processInfo.environment["ARC_REPLICA_DISABLE_NETWORK"] != "1"
        else { return }
        self.page = page
        _ = page.web.perform(setter, with: self)
    }

    func cancel() {
        loading?.cancel()
        loading = nil
        accepted = nil
        declineRemaining()
    }

    private func declineRemaining() {
        for candidate in pending { candidate.decide(nil) }
        pending.removeAll()
    }

    @objc(webView:shouldLoadIconWithParameters:completionHandler:)
    func webView(
        _ web: WKWebView, shouldLoadIcon parameters: NSObject,
        completionHandler decide: @escaping (ImageReply?) -> Void
    ) {
        guard let page, page.web === web, page.store?.owns(page) == true, let url = web.url,
            FaviconRepository.siteRoot(for: url) != nil
        else {
            decide(nil)
            return
        }
        let type =
            parameters.responds(to: NSSelectorFromString("iconType"))
            ? parameters.value(forKey: "iconType") as? NSNumber : nil
        let attributes =
            parameters.responds(to: NSSelectorFromString("attributes"))
            ? parameters.value(forKey: "attributes") as? [String: String] : nil
        let priority: Priority
        if type?.intValue != 0 {
            priority = .touch
        } else if let rel = attributes?["rel"] {
            priority =
                rel.lowercased().split(whereSeparator: { $0.isWhitespace }).contains("alternate")
                ? .alternate : .declared
        } else {
            priority = .implicit
        }
        pending.append(Candidate(priority: priority, media: attributes?["media"], decide: decide))

        // WebKit may deliver the next candidate while an earlier touch icon is loading.
        // Keep its ordering among equal candidates and let a later, better icon replace a fallback.
        if loading == nil {
            loading = Task { await load(web: web, document: FaviconRepository.documentURL(for: url)) }
        }
    }

    private func load(web: WKWebView, document: URL) async {
        defer {
            if !Task.isCancelled {
                declineRemaining()
                loading = nil
            }
        }
        while !Task.isCancelled, web.url.map(FaviconRepository.documentURL) == document,
            let index = pending.indices.min(by: {
                pending[$0].priority.rawValue < pending[$1].priority.rawValue
            })
        {
            let candidate = pending.remove(at: index)
            if let accepted, accepted.rawValue <= candidate.priority.rawValue {
                candidate.decide(nil)
                continue
            }
            if let media = candidate.media, !media.isEmpty {
                await page?.waitUntilLive()
                let matches =
                    await invokeWebScript(
                        on: web, "return matchMedia(query).matches",
                        arguments: ["query": media], contentWorld: .defaultClient) as? Bool
                guard matches == true, !Task.isCancelled else {
                    candidate.decide(nil)
                    continue
                }
            }
            let bytes: NSData? = await withCheckedContinuation { continuation in
                candidate.decide { continuation.resume(returning: $0) }
            }
            guard !Task.isCancelled, let bytes, (1...FaviconRepository.maximumBytes).contains(bytes.length),
                let png = try? await IconImage.thumbnailPNG(bytes as Data)
            else { continue }
            guard !Task.isCancelled, let page, page.web === web,
                web.url.map(FaviconRepository.documentURL) == document,
                let store = page.store, store.owns(page)
            else { return }
            accepted = candidate.priority
            let scope = store.faviconScope(profileID: page.profileID, spaceID: page.isolatedSpace)
            if let change = await store.favicons.store(png, for: document, profileID: scope) {
                store.faviconUpdates.send(change)
            }
        }
    }
}

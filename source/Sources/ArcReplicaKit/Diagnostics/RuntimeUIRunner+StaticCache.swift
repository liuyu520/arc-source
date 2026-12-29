import ArcReplicaCore
import SwiftUI
import WebKit

extension RuntimeUIRunner {
    /// 「资源缓存」. The probe server answers every request with `Cache-Control: no-store`, so
    /// WebKit itself has to download `/private-file` again each time. Each page below gets its own
    /// throwaway WebKit store, which leaves only the app cache able to answer without a request.
    static func checkStaticResourceCache(
        store: BrowserStore, window: NSWindow, output: URL, record: @escaping (ArcVerificationCheck) -> Void
    ) async throws {
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        let origin = "http://127.0.0.1:\(port)"
        let path = "/private-file"
        let profile = store.state.currentSpace.profileID
        let previous = store.state.staticResourceCacheRules
        store.staticResourceCache.removeAll()
        defer {
            store.change { $0.staticResourceCacheRules = previous }
            store.staticResourceCache.removeAll()
        }
        guard let rule = StaticResourceCacheRule(urlPrefix: origin + "/") else {
            throw StateError.invalid("The probe address is not a valid cache prefix")
        }
        store.change { $0.staticResourceCacheRules = nil }

        func hits() -> Int { server.recordedPaths().filter { $0 == path }.count }
        func open(_ address: String) async throws -> WebController {
            let page = WebController(profileID: profile, store: store, dataStore: .nonPersistent(), transient: true)
            try await IntegrationRunner.navigation(page) { page.load(address) }
            return page
        }
        let probe = """
            const response = await fetch('\(path)');
            const bytes = (await response.arrayBuffer()).byteLength;
            return JSON.stringify({
              status: response.status, bytes: bytes, url: response.url, type: response.type,
              contentType: response.headers.get('content-type')
            });
            """
        func fetchFixture(_ page: WebController) async throws -> [String: Any] {
            let text = try await page.web.callAsyncJavaScript(probe, arguments: [:], in: nil, contentWorld: .page) as? String
            let data = Data((text ?? "{}").utf8)
            return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
        }
        let expected = Data("private fixture".utf8).count

        // Without a rule the request goes to the server and nothing is saved.
        let unruled = try await open(origin + "/private.html")
        defer { unruled.dispose() }
        let first = try await fetchFixture(unruled)
        check(
            "Without a cache rule a no-store resource is downloaded and not kept",
            hits() == 1 && first["status"] as? Int == 200 && first["bytes"] as? Int == expected
                && store.staticResourceCache.statistics.entries == 0)

        check("A cache rule can be saved for the site", store.change { $0.staticResourceCacheRules = [rule] })
        let filling = try await open(origin + "/private.html")
        defer { filling.dispose() }
        let downloaded = try await fetchFixture(filling)
        let stored = await IntegrationRunner.waitFor { store.staticResourceCache.statistics.entries == 1 }
        check(
            "The first request under a cache rule is downloaded and then saved",
            hits() == 2 && downloaded["status"] as? Int == 200 && stored)

        let served = try await open(origin + "/private.html")
        defer { served.dispose() }
        let cached = try await fetchFixture(served)
        let sameURL = (cached["url"] as? String)?.hasSuffix(path) == true
        check(
            "A new page in a throwaway store reads the resource without a request",
            hits() == 2 && cached["status"] as? Int == 200 && cached["bytes"] as? Int == expected
                && cached["type"] as? String == "basic" && sameURL
                && cached["contentType"] as? String == "application/octet-stream")

        // Changing the rules reaches pages that are already open.
        store.change { $0.staticResourceCacheRules = nil }
        let afterRemoval = try await fetchFixture(served)
        check(
            "Removing the rule makes an open page download again",
            hits() == 3 && afterRemoval["bytes"] as? Int == expected)
        store.change { $0.staticResourceCacheRules = [rule] }
        _ = try await fetchFixture(served)
        check("Restoring the rule makes the same open page use the cache again", hits() == 3)

        // A different origin must not read the entry, through fetch or by calling the handler itself.
        // Its own fetch still reaches the server, as it would without the feature; the browser then
        // withholds the response because the fixture sends no CORS header.
        let stranger = try await open("http://localhost:\(port)/private.html")
        defer { stranger.dispose() }
        let before = hits()
        let crossOrigin = """
            let rejected = false;
            try { await fetch('\(origin + path)'); } catch (error) { rejected = error instanceof TypeError; }
            const direct = await window.webkit.messageHandlers.arcStaticCache.postMessage({ op: 'get', url: '\(origin + path)' });
            return JSON.stringify({ rejected: rejected, direct: direct });
            """
        let raw = try await stranger.web.callAsyncJavaScript(crossOrigin, arguments: [:], in: nil, contentWorld: .page) as? String
        let outsider = (try? JSONSerialization.jsonObject(with: Data((raw ?? "{}").utf8)) as? [String: Any]) ?? [:]
        check(
            "Another origin cannot read the cached resource",
            hits() == before + 1 && outsider["rejected"] as? Bool == true && outsider["direct"] as? Bool == false)
        _ = window
    }
}

import ArcReplicaCore
import CryptoKit
import Foundation
import WebKit

/// One observer per persistent WebKit store, shared by all of the profile's windows.
@MainActor final class ProfileCookieLifetime: NSObject, WKHTTPCookieStoreObserver {
    static let loginDomains: Set<String> = ["github.com", "google.com"]
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private let jar: WKHTTPCookieStore
    private var sites: [LoginCookieSite]
    struct Metrics: Codable {
        var scans = 0
        var scanMilliseconds = 0.0
        var writes = 0
    }
    private(set) var metrics = Metrics()

    private func scan(_ completion: @escaping ([HTTPCookie]) -> Void) {
        let start = ProcessInfo.processInfo.systemUptime
        metrics.scans += 1
        jar.getAllCookies { cookies in
            self.metrics.scanMilliseconds += (ProcessInfo.processInfo.systemUptime - start) * 1000
            completion(cookies)
        }
    }
    private let receiptKey: String
    private var receipts: Set<String>
    private var busy = false
    private var dirty = false
    private var stopped = false
    private var waiters: [() -> Void] = []

    convenience init?(store: WKWebsiteDataStore, domains: Set<String>) {
        self.init(
            store: store, sites: domains.sorted().compactMap { LoginCookieSite($0, includesSubdomains: true) }
        )
    }

    init?(store: WKWebsiteDataStore, sites: [LoginCookieSite]) {
        guard store.isPersistent else { return nil }
        self.sites = sites
        jar = store.httpCookieStore
        receiptKey = "ArcReplica.CookieLifetime.v1." + (store.identifier?.uuidString ?? "default")
        receipts = Set(UserDefaults.standard.stringArray(forKey: receiptKey) ?? [])
        super.init()
        jar.add(self)
        refresh()
    }

    func cookiesDidChange(in cookieStore: WKHTTPCookieStore) { refresh() }

    func stop() {
        stopped = true
        jar.remove(self)
        finishPass()
    }

    func pageDidFinish(at url: URL?) {
        // WebKit doesn't notify observers of every mutation (notably store-level writes).
        // A completed allowlisted navigation is a second opportunity without polling every tab.
        if let host = url?.host, matches(host) { refresh() }
    }

    private func matches(_ domain: String) -> Bool {
        sites.contains { $0.matches(domain) }
    }

    /// The receipt identifies only a scope and the expiry we wrote. No cookie value or restorable
    /// cookie is stored. A server reset to session or to a different expiry is a new decision.
    private func receipt(_ cookie: HTTPCookie, expiry: Date) -> String {
        let partition = cookie.properties?[HTTPCookiePropertyKey("StoragePartition")] as? String ?? ""
        let parts = [
            cookie.domain, cookie.path, cookie.name, partition,
            String(Int64(expiry.timeIntervalSince1970.rounded(.down))),
        ]
        return Data(SHA256.hash(data: Data(parts.joined(separator: "\0").utf8))).base64EncodedString()
    }

    private func extended(_ cookie: HTTPCookie, now: Date, threshold: Date) -> HTTPCookie? {
        if let expiry = cookie.expiresDate, expiry <= now { return nil }
        let base: Date
        if cookie.isSessionOnly || cookie.expiresDate == nil {
            base = now
        } else if let expiry = cookie.expiresDate, expiry < threshold {
            base = expiry
        } else {
            return nil
        }
        guard var properties = cookie.properties,
            let expiry = Self.calendar.date(byAdding: .month, value: 3, to: base)
        else { return nil }
        // Max-Age takes precedence over Expires. Never turn a deletion into a live cookie.
        if let age = properties[.maximumAge], let seconds = Double(String(describing: age)), seconds <= 0 {
            return nil
        }
        properties.removeValue(forKey: .maximumAge)
        properties.removeValue(forKey: .discard)
        properties[.expires] = expiry
        // Copy the whole property bag, not just name/value: preserve host-only vs domain,
        // path, Secure, HttpOnly, SameSite and the storage partition supplied by WebKit.
        guard let result = HTTPCookie(properties: properties), !result.isSessionOnly,
            result.expiresDate != nil, result.domain == cookie.domain, result.path == cookie.path,
            result.isHTTPOnly == cookie.isHTTPOnly, result.isSecure == cookie.isSecure,
            result.sameSitePolicy == cookie.sameSitePolicy
        else { return nil }
        return result
    }

    func configure(_ newSites: [LoginCookieSite]) {
        guard sites != newSites else { return }
        sites = newSites
        refresh()
    }

    private var navigating = Set<UUID>()

    func navigation(_ tab: UUID, waitingFor url: URL?) {
        if let host = url?.host, matches(host) {
            navigating.insert(tab)
            if busy { dirty = true }
        } else if navigating.remove(tab) != nil, navigating.isEmpty {
            refresh()
        }
    }

    private var clearing = 0
    private var writeInFlight = false
    private var drain: [CheckedContinuation<Void, Never>] = []

    func clear(_ site: LoginCookieSite) async {
        await whileRenewalPaused {
            let cookies = await jar.allCookies()
            for cookie in cookies where site.matches(cookie.domain) { await jar.deleteCookie(cookie) }
        }
    }

    func whileRenewalPaused(_ operation: () async -> Void) async {
        clearing += 1
        if busy { dirty = true }
        if writeInFlight { await withCheckedContinuation { drain.append($0) } }
        await operation()
        clearing -= 1
        refresh()
    }

    private func refresh() {
        guard !stopped, clearing == 0, navigating.isEmpty else { return }
        guard !busy else {
            dirty = true
            return
        }
        guard !sites.isEmpty else {
            finishPass()
            return
        }
        busy = true
        scan { [weak self] cookies in
            guard let self, !self.stopped else { return }
            // If WebKit notified us of a change during this read, discard the snapshot rather
            // than enqueueing stale cookies after a logout or a token rotation.
            guard !self.dirty else {
                self.finishPass()
                return
            }
            let now = Date()
            let threshold = Self.calendar.date(byAdding: .month, value: 6, to: now)!
            var keep = Set<String>()
            var candidates: [HTTPCookie] = []
            for cookie in cookies where self.matches(cookie.domain) {
                if !cookie.isSessionOnly, let expiry = cookie.expiresDate {
                    let stamp = self.receipt(cookie, expiry: expiry)
                    if self.receipts.contains(stamp) {
                        keep.insert(stamp)
                        continue
                    }
                }
                if self.extended(cookie, now: now, threshold: threshold) != nil { candidates.append(cookie) }
            }
            if self.receipts != keep {
                self.receipts = keep
                if keep.isEmpty {
                    UserDefaults.standard.removeObject(forKey: self.receiptKey)
                } else {
                    UserDefaults.standard.set(Array(keep), forKey: self.receiptKey)
                }
            }
            self.revalidate(candidates[...])
        }
    }

    // WebKit has no compare-and-set API. Never submit a batch copied from an old scan:
    // re-read each candidate, drop changed snapshots, and keep only one IPC write outstanding.
    private func revalidate(_ candidates: ArraySlice<HTTPCookie>) {
        guard let original = candidates.first, !dirty, !stopped, clearing == 0 else {
            finishPass()
            return
        }
        scan { current in
            guard !self.dirty, !self.stopped, self.clearing == 0 else {
                self.finishPass()
                return
            }
            let now = Date()
            let threshold = Self.calendar.date(byAdding: .month, value: 6, to: now)!
            guard
                let fresh = current.first(where: { item in
                    item.name == original.name && item.domain == original.domain && item.path == original.path
                        && item.value == original.value && item.isSessionOnly == original.isSessionOnly
                        && item.expiresDate == original.expiresDate && item.isSecure == original.isSecure
                        && item.isHTTPOnly == original.isHTTPOnly
                        && item.sameSitePolicy == original.sameSitePolicy
                        && (item.properties?[HTTPCookiePropertyKey("StoragePartition")] as? String)
                            == (original.properties?[HTTPCookiePropertyKey("StoragePartition")] as? String)
                }), self.matches(fresh.domain),
                let update = self.extended(fresh, now: now, threshold: threshold),
                let expiry = update.expiresDate
            else {
                self.revalidate(candidates.dropFirst())
                return
            }
            self.writeInFlight = true
            self.jar.setCookie(update) {
                self.writeInFlight = false
                self.metrics.writes += 1
                let pending = self.drain
                self.drain.removeAll()
                for waiter in pending { waiter.resume() }
                guard !self.stopped else { return }
                self.receipts.insert(self.receipt(update, expiry: expiry))
                UserDefaults.standard.set(Array(self.receipts), forKey: self.receiptKey)
                self.revalidate(candidates.dropFirst())
            }
        }
    }

    private func finishPass() {
        busy = false
        if dirty && !stopped {
            dirty = false
            refresh()
            return
        }
        let ready = waiters
        waiters.removeAll()
        for waiter in ready { waiter() }
    }

    /// Include cookies set just before Cmd-Q / closing the last window. AppKit runs a nested
    /// event loop while termination is deferred, so use WebKit callbacks and a native timer.
    static func flush(_ profiles: [ProfileCookieLifetime], completion: @escaping (Bool) -> Void) {
        var remaining = profiles.count
        guard remaining > 0 else {
            completion(true)
            return
        }
        let deadline = Timer(timeInterval: 5, repeats: false) { _ in
            MainActor.assumeIsolated {
                guard remaining > 0 else { return }
                remaining = 0
                completion(false)
            }
        }
        for mode in [RunLoop.Mode.common, .modalPanel, .eventTracking] {
            RunLoop.main.add(deadline, forMode: mode)
        }
        for profile in profiles {
            profile.waiters.append {
                guard remaining > 0 else { return }
                remaining -= 1
                if remaining == 0 {
                    deadline.invalidate()
                    completion(true)
                }
            }
            profile.refresh()
        }
    }
}

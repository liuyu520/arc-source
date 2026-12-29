import AppKit
import ArcReplicaCore
import WebKit

@MainActor enum CookieLifetimeCheck {
    // Never direct an integration check at a user's normal session, store or a remote login.
    static var fixture: URL? {
        let args = CommandLine.arguments
        guard args.contains("--cookie-lifetime-test"), let i = args.firstIndex(of: "--fixture"),
            args.indices.contains(i + 1), let url = URL(string: args[i + 1]),
            url.scheme == "http", url.host == "127.0.0.1", url.port != nil,
            let file = ProcessInfo.processInfo.environment["ARC_REPLICA_STATE"],
            URL(fileURLWithPath: file).resolvingSymlinksInPath().path.hasPrefix(
                FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path + "/")
        else { return nil }
        return url
    }

    static func run(store: BrowserStore, window: NSWindow, fixture: URL, stage: String, output: URL) async {
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ ok: Bool) { checks.append(.init(name: name, passed: ok)) }
        let profile = store.state.profiles[0].id
        let data = store.dataStore(profile)
        let page = store.makeTransientController(profileID: profile) as! WebController
        let facts = output.deletingLastPathComponent().appendingPathComponent("expiry.json")
        func visit(_ path: String, _ expected: String, in otherPage: WebController? = nil) async throws {
            let page = otherPage ?? page
            try await IntegrationRunner.navigation(page) {
                page.load(fixture.appendingPathComponent(path).absoluteString)
            }
            let body = try await page.web.evaluateJavaScript("document.body.textContent.trim()") as? String
            check("HTTP GET /\(path): \(expected)", body == expected)
        }
        func seed(_ field: String, _ host: String) async throws {
            guard let url = URL(string: "https://" + host),
                let cookie = HTTPCookie.cookies(withResponseHeaderFields: ["Set-Cookie": field], for: url)
                    .first
            else { throw StateError.invalid("Invalid cookie fixture") }
            await data.httpCookieStore.setCookie(cookie)
        }
        func months(_ n: Int, from date: Date) -> Date {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0)!
            return calendar.date(byAdding: .month, value: n, to: date)!
        }
        do {
            if stage == "space-isolation" {
                try await checkSpaceIsolation(store: store, window: window, fixture: fixture, check: check)
            } else if stage == "retry" || stage == "direct" {
                try await visit("protected", "signed-out")
                let url = fixture.appendingPathComponent("slow-" + stage)
                guard let id = store.open(url.absoluteString, route: false),
                    await IntegrationRunner.waitFor({
                        (store.cachedActiveController as? WebController)?.web.window === window
                            && FileManager.default.fileExists(atPath: output.appendingPathExtension("pending").path)
                    })
                else { throw StateError.invalid("Server did not receive the visible tab's slow request") }
                store.change { $0.renameTab(id, title: "Quit check " + stage) }
                // The launcher's usual last-window close enters AppDelegate's real termination path.
                pressQuitChoice(stage, store: store, output: output)
            } else if stage == "restore-retry" || stage == "restore-direct" {
                let branch = String(stage.dropFirst("restore-".count))
                let url = fixture.appendingPathComponent("slow-" + branch)
                guard await IntegrationRunner.waitFor({
                    guard let restored = store.cachedActiveController as? WebController else { return false }
                    return store.selectedTab?.customTitle == "Quit check " + branch
                        && restored.web.window === window && restored.web.url == url && !restored.web.isLoading
                }), let restored = store.cachedActiveController as? WebController else {
                    throw StateError.invalid("Relaunch did not restore the selected test tab: " + branch)
                }
                let body = try await restored.web.evaluateJavaScript("document.body.textContent.trim()") as? String
                check("Relaunch renders the saved tab: " + branch, body == "restored-tab")
                try await visit("protected", branch == "retry" ? "signed-in" : "signed-out")
                if branch == "retry" {
                    let auth = await IntegrationRunner.cookies(data).first { $0.name == "auth" }
                    check("Retried HTTP login survives relaunch with a persistent expiry",
                          auth?.isSessionOnly == false && auth?.expiresDate != nil)
                }
            } else if stage == "seed" {
                let now = Date()
                try JSONEncoder().encode(["seed": now]).write(to: facts)
                try await seed("gh=sample; Path=/account; HttpOnly; Secure; SameSite=Strict", "github.com")
                try await seed(
                    "gg=sample; Domain=google.com; Path=/; Secure; Max-Age=86400", "www.google.com")
                try await seed("account=sample; Path=/; Secure", "accounts.google.com")
                try await seed("decoy=sample; Path=/; Secure", "notgithub.com")
                try await seed("outside=sample; Path=/; Secure; Max-Age=86400", "google.com.example")
                let dates = DateFormatter()
                dates.locale = Locale(identifier: "en_US_POSIX")
                dates.timeZone = TimeZone(secondsFromGMT: 0)
                dates.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
                for (name, delta) in [("below", -120.0), ("above", 120.0)] {
                    let expiry = dates.string(from: months(6, from: now).addingTimeInterval(delta))
                    try await seed("\(name)=sample; Path=/; Secure; Expires=\(expiry)", "github.com")
                }
                try await visit("login", "login-issued")
                // Inspect both the fixture's HTTP response cookie and the seeded host-only cookie.
                let limit = ContinuousClock.now + .seconds(4)
                var live = false
                repeat {
                    let cookies = await IntegrationRunner.cookies(data)
                    live = ["auth", "gh"].allSatisfy { name in
                        cookies.contains { $0.name == name && !$0.isSessionOnly && $0.expiresDate != nil }
                    }
                    if !live { try await Task.sleep(for: .milliseconds(25)) }
                } while !live && ContinuousClock.now < limit
                check("WebKit updates a live session cookie before window close", live)
            } else {
                let previous = try JSONDecoder().decode([String: Date].self, from: Data(contentsOf: facts))
                let cookies = await IntegrationRunner.cookies(data)
                func cookie(_ name: String) -> HTTPCookie? { cookies.first { $0.name == name } }
                func near(_ name: String, _ expected: Date, tolerance: Double = 10) -> Bool {
                    guard let expiry = cookie(name)?.expiresDate else { return false }
                    return abs(expiry.timeIntervalSince(expected)) < tolerance
                }
                if stage == "reopen" {
                    guard let now = previous["seed"] else {
                        throw StateError.invalid("Missing seed timestamp")
                    }
                    try await visit("protected", "signed-in")
                    for name in ["auth", "gh", "account"] {
                        check(
                            "\(name): session became three calendar months", near(name, months(3, from: now)))
                    }
                    check(
                        "Google Domain/Max-Age: add three months to the site's expiry",
                        cookie("gg")?.domain == ".google.com"
                            && near("gg", months(3, from: now.addingTimeInterval(86400))))
                    check(
                        "Short HTTP Max-Age retained its remaining 31 days",
                        near("short", months(3, from: now.addingTimeInterval(31 * 86400))))
                    check("Long HTTP Max-Age unchanged", near("long", now.addingTimeInterval(240 * 86400)))
                    let threshold = months(6, from: now)
                    check(
                        "Expires just below six months is extended from its original date",
                        near("below", months(3, from: threshold.addingTimeInterval(-120))))
                    check(
                        "Expires just above six months is unchanged",
                        near("above", threshold.addingTimeInterval(120)))
                    check(
                        "Lookalike and suffix lookalike not renewed",
                        cookie("decoy") == nil && near("outside", now.addingTimeInterval(86400)))
                    let gh = cookie("gh")
                    check(
                        "Host-only, path, HttpOnly, Secure and SameSite preserved",
                        gh?.domain == "github.com" && gh?.path == "/account" && gh?.isHTTPOnly == true
                            && gh?.isSecure == true && gh?.sameSitePolicy?.rawValue.lowercased() == "strict")
                    let other = WKWebsiteDataStore.nonPersistent()
                    check(
                        "Ephemeral store refuses the policy",
                        ProfileCookieLifetime(store: other, domains: ["github.com"]) == nil)
                    var otherID = UUID()
                    store.change { otherID = $0.addProfile(name: "Isolated cookie check") }
                    let isolated = await IntegrationRunner.cookies(store.dataStore(otherID))
                    check(
                        "Second profile does not receive login cookies",
                        !isolated.contains { ["auth", "gh", "gg"].contains($0.name) })
                    var next = previous
                    next["gh"] = gh?.expiresDate
                    next["gg"] = cookie("gg")?.expiresDate
                    next["rotate"] = Date()
                    try JSONEncoder().encode(next).write(to: facts)
                    try await visit("rotate", "expiry-reset")
                    let second = store.makeTransientController(profileID: profile) as! WebController
                    defer { second.dispose() }
                    for (path, issued, identity) in [
                        ("switch", "switch-issued", "account-B"),
                        ("logout", "logout-issued", "signed-out"),
                    ] {
                        // Submit both navigations before waiting for either one. Both tabs use
                        // the same real WebKit data store; the server identifies the final user.
                        let browsing = Task { @MainActor in
                            try await IntegrationRunner.navigation(page) {
                                page.load(fixture.appendingPathComponent("protected").absoluteString)
                            }
                        }
                        try await visit(path, issued, in: second)
                        try await browsing.value
                        try await visit("protected", identity)
                    }
                } else if stage == "logged-out" {
                    try await visit("protected", "signed-out")
                    check("Deleted HttpOnly cookie was not restored", cookie("auth") == nil)
                    for name in ["gh", "gg"] {
                        check(
                            "\(name): observer callbacks and repeated launches do not compound renewal",
                            cookie(name)?.expiresDate == previous[name] && previous[name] != nil)
                    }
                    guard let rotated = previous["rotate"] else {
                        throw StateError.invalid("Missing rotation timestamp")
                    }
                    check(
                        "A newly issued lifetime is renewed independently",
                        near("short", months(3, from: rotated.addingTimeInterval(2 * 86400))))
                    guard data.identifier == profile else {
                        throw StateError.invalid("Not a disposable store")
                    }
                    let rules = store.loginSites(profile)
                    guard let exact = LoginCookieSite("127.0.0.1", includesSubdomains: false),
                        let other = store.state.profiles.first(where: { $0.id != profile })
                    else { throw StateError.invalid("Missing test profiles") }
                    store.setLoginSites([], for: profile)
                    try await visit("login", "login-issued")
                    try await visit("protected", "signed-in")
                    check(
                        "Stopping renewal preserves login but leaves new cookie session-only",
                        await IntegrationRunner.cookies(data).first { $0.name == "auth" }?.isSessionOnly
                            == true)
                    check(
                        "Changing one profile leaves other rules intact", !store.loginSites(other.id).isEmpty)
                    store.setLoginSites([exact], for: profile)
                    await store.clearLoginSite(exact, for: profile)
                    try await visit("protected", "signed-out")
                    check(
                        "Site clear preserves unrelated cookies",
                        await IntegrationRunner.cookies(data).contains { $0.name == "gh" })
                    store.setLoginSites(rules, for: profile)
                    await data.removeData(ofTypes: [WKWebsiteDataTypeCookies], modifiedSince: .distantPast)
                    let remaining = await IntegrationRunner.cookies(data)
                    check("Clearing the test profile leaves no cookies", remaining.isEmpty)
                } else {
                    throw StateError.invalid("Unknown check stage")
                }
            }
            if let metrics = store.cookieMetrics(profile) {
                try JSONEncoder().encode(metrics).write(to: output.appendingPathExtension("metrics"))
            }
            // A named, random store is used even for the first profile; never touch .default().
            check("Disposable, persistent WebKit store", data.identifier == profile && data.isPersistent)
        } catch { check(error.localizedDescription, false) }
        page.dispose()
        let failed = checks.filter { !$0.passed }.count
        try? JSONEncoder().encode(
            ArcVerificationReport(checks: checks, passed: checks.count - failed, failed: failed)
        ).write(to: output)
    }

    private static func pressQuitChoice(_ stage: String, store: BrowserStore, output: URL) {
        let before = store.state
        let closing = ContinuousClock.now
        // A terminateLater reply and NSAlert.runModal both use nested AppKit run loops.
        let timer = Timer(timeInterval: 0.05, repeats: true) { timer in
            MainActor.assumeIsolated {
                guard let modal = NSApp.modalWindow,
                    let direct = RuntimeUIRunner.control("直接退出", role: .button, in: modal),
                    let retry = RuntimeUIRunner.control("重试续期", role: .button, in: modal),
                    let press = (stage == "retry" ? retry : direct).accessibilityPerformPress
                else { return }
                timer.invalidate()
                let disk = try? store.repository.load()
                let saved = disk?.tabs == before.tabs && disk?.profiles == before.profiles
                    && disk?.downloadRecords == before.downloadRecords
                // AppKit's alert button cell can return false even after performing the action.
                // The process driver verifies its effect while the HTTP response is still held.
                _ = press()
                let checks = [
                    ArcVerificationCheck(name: "Cookie prompt waits for the five-second deadline: " + stage,
                                         passed: closing.duration(to: .now) >= .milliseconds(4900)),
                    ArcVerificationCheck(name: "Session on disk before cookie decision: " + stage, passed: saved),
                ]
                do {
                    try JSONEncoder().encode(checks).write(to: output.appendingPathExtension("choice"), options: .atomic)
                } catch { fputs("Could not record quit choice: \(error)\n", stderr) }
            }
        }
        for mode in [RunLoop.Mode.common, .modalPanel, .eventTracking] {
            RunLoop.main.add(timer, forMode: mode)
        }
    }

    private static func checkSpaceIsolation(
        store: BrowserStore, window: NSWindow, fixture: URL, check: (String, Bool) -> Void
    ) async throws {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "--shared-fixture"), args.indices.contains(index + 1),
            let shared = URL(string: args[index + 1]), shared.scheme == "http", shared.host == "127.0.0.1",
            shared.port != nil, shared.port != fixture.port,
            let a = store.state.spaces.first, let b = store.state.spaces.dropFirst().first,
            a.profileID == b.profileID
        else { throw StateError.invalid("Invalid Space isolation fixture") }
        check(
            "Production rule checks each site's scheme and exact host",
            [
                "http://123.57.78.161", "http://123.57.78.161:8080/path",
                "http://user@123.57.78.161/path",
                "https://chatgpt.com", "https://chatgpt.com:8443/c/abc",
                "https://ChatGPT.com/path", "HTTPS://chatgpt.com/path",
                "https://user@chatgpt.com/", "https://chatgpt.com.",
            ].allSatisfy { store.isolatesWebsite(URL(string: $0)!, profileID: a.profileID) }
                && [
                    "https://123.57.78.161/path", "http://123.57.78.161.example/path",
                    "http://123.57.78.161@localhost/path",
                    "http://chatgpt.com/path", "https://www.chatgpt.com/path",
                    "https://chatgpt.com.example/path", "https://notchatgpt.com/path",
                    "https://chatgpt.com@localhost/path", "https://evil.com/chatgpt.com",
                    "https://evil.com/?next=https://chatgpt.com",
                ].allSatisfy { !store.isolatesWebsite(URL(string: $0)!, profileID: a.profileID) })
        let account = fixture.appendingPathComponent("space-account")
        let retired = ArcIdentity.uuid("removed-cookie-fixture-space")
        func openPage(in space: UUID) async throws -> WebController {
            store.change { $0.switchSpace(space) }
            guard let id = store.open(account.absoluteString, route: false), let tab = store.tab(id),
                tab.spaceID == space, let page = store.controller(tab) as? WebController
            else {
                throw StateError.invalid("Isolated site was not opened in its requested Space")
            }
            guard await IntegrationRunner.waitFor({ page.web.url == account && !page.web.isLoading }) else {
                throw StateError.invalid("Initial isolated account page did not finish loading")
            }
            return page
        }
        func visit(_ url: URL, in page: WebController, expected: String, label: String) async throws {
            do { try await IntegrationRunner.navigation(page) { page.load(url.absoluteString) } } catch {
                throw StateError.invalid(
                    "\(label): \((error as NSError).domain) \((error as NSError).code) \(error.localizedDescription)"
                )
            }
            let body = try await page.web.evaluateJavaScript("document.body.textContent.trim()") as? String
            check(label, body == expected)
        }
        func checkAccount(_ origin: URL, profile: UUID, space: UUID, expected: String, label: String)
            async throws
        {
            let page =
                store.makeTransientController(profileID: profile, websiteSpace: space) as! WebController
            defer { page.dispose() }
            try await visit(
                origin.appendingPathComponent("space-account"), in: page, expected: expected, label: label)
        }
        if args.contains("clear") {
            guard let other = store.state.spaces.first(where: { $0.profileID != a.profileID }) else {
                throw StateError.invalid("Missing control Profile")
            }
            let primary = store.dataStore(a.profileID)
            let before = await IntegrationRunner.cookies(primary)
            check(
                "Cache-only clearing preserved the Profile cookie across relaunch",
                before.contains { $0.name == "space_auth" })
            check(
                "Settings clears data for the selected Profile",
                await RuntimeUIRunner.clearBrowsingDataInSettings(store: store, window: window))
            try await checkAccount(
                shared, profile: a.profileID, space: a.id, expected: "none",
                label: "Clearing the Profile removes its ordinary site's cookie")
            for id in [a.id, b.id, retired] {
                try await checkAccount(
                    fixture, profile: a.profileID, space: id, expected: "none",
                    label: "Clearing the Profile removes the isolated cookie for \(id)")
            }
            try await checkAccount(
                shared, profile: other.profileID, space: other.id, expected: "b",
                label: "The other Profile retains its ordinary site's cookie")
            try await checkAccount(
                fixture, profile: other.profileID, space: other.id, expected: "b",
                label: "The other Profile retains its isolated site's cookie")
            return
        }
        let first = try await openPage(in: a.id)
        let second = try await openPage(in: b.id)
        check("Opening the isolated URL does not reuse a tab in another Space", first.id != second.id)
        if args.contains("initial") {
            try await visit(
                fixture.appendingPathComponent("space-a"), in: first, expected: "space-a",
                label: "Space A receives a cookie")
            try await visit(
                account, in: second, expected: "none", label: "Space B never sends Space A's cookie")
            try await visit(
                fixture.appendingPathComponent("space-b"), in: second, expected: "space-b",
                label: "Space B receives its own cookie")
        }
        try await visit(account, in: first, expected: "a", label: "Space A sends its own cookie")
        try await visit(account, in: second, expected: "b", label: "Space B sends its own cookie")
        if args.contains("reopen") {
            try await checkAccount(
                fixture, profile: a.profileID, space: retired, expected: "b",
                label: "The removed Space's website cookie persisted to the next launch")
            let cached =
                try await second.web.callAsyncJavaScript(
                    "return (await caches.keys()).includes('space-fixture')", arguments: [:], in: nil,
                    contentWorld: .page) as? Bool
            await store.clearBrowsingData(
                profileID: a.profileID, history: false, cookies: false, cache: true, since: .distantPast)
            store.message = nil
            let after =
                try await second.web.callAsyncJavaScript(
                    "return (await caches.keys()).includes('space-fixture')", arguments: [:], in: nil,
                    contentWorld: .page) as? Bool
            check(
                "Cache-only clearing removes an isolated Space's stored response",
                cached == true && after == false)
        }
        if args.contains("initial") {
            let sharedAccount = shared.appendingPathComponent("space-account")
            let opened = try await second.web.evaluateJavaScript(
                "window.open(URL.createObjectURL(new Blob(['Space B file'], {type: 'text/plain'}))) !== null")
            let loaded = await IntegrationRunner.waitFor {
                guard let child = store.cachedActiveController as? WebController else { return false }
                return child.web.url?.scheme == "blob" && !child.web.isLoading
            }
            let child = store.cachedActiveController as? WebController
            let body = try? await child?.web.evaluateJavaScript("document.body.textContent.trim()")
            check(
                "A file opened by an isolated page loads in the opener's Space",
                opened as? Bool == true && loaded && body as? String == "Space B file"
                    && child?.web.configuration.websiteDataStore === second.web.configuration.websiteDataStore
            )
            if let child, child !== second {
                try await visit(
                    account, in: child, expected: "b", label: "The child sends only Space B's cookie")
                try await visit(
                    sharedAccount, in: child, expected: "none",
                    label: "Leaving an isolated child restores the ordinary Profile store")
                store.close(child.id)
                store.select(second.id)
            }
            try await visit(
                sharedAccount, in: first, expected: "none",
                label: "Leaving the isolated site restores the Profile store")
            try await visit(
                shared.appendingPathComponent("space-a"), in: first, expected: "space-a",
                label: "Ordinary site sets a Profile cookie")
            try await visit(
                sharedAccount, in: second, expected: "a", label: "Ordinary site shares cookies across Spaces")
            try await visit(
                shared.appendingPathComponent("space-redirect"), in: second, expected: "b",
                label: "HTTP redirect to the isolated site uses Space B's store")
            _ = try await second.web.callAsyncJavaScript(
                "const cache = await caches.open('space-fixture'); await cache.put('/sample', new Response('cached')); return true",
                arguments: [:], in: nil, contentWorld: .page)
            var other = UUID(), space = UUID()
            store.change { state in
                other = state.addProfile(name: "Untouched")
                space = state.addSpace(title: "Control", profileID: other)
                state.spaces.append(Space(id: retired, profileID: a.profileID, title: "Removed"))
                state.switchSpace(a.id)
            }
            let control =
                store.makeTransientController(profileID: other, websiteSpace: space) as! WebController
            let removed =
                store.makeTransientController(profileID: a.profileID, websiteSpace: retired) as! WebController
            defer { control.dispose(); removed.dispose() }
            try await visit(
                shared.appendingPathComponent("space-b"), in: control, expected: "space-b",
                label: "The other Profile sets a persistent cookie")
            try await visit(
                fixture.appendingPathComponent("space-b"), in: control, expected: "space-b",
                label: "The other Profile's isolated Space sets a persistent cookie")
            try await visit(
                fixture.appendingPathComponent("space-b"), in: removed, expected: "space-b",
                label: "The Space sets a persistent cookie before deletion")
            store.change { $0.deleteSpace(retired) }
        }
        // Reopening the application must not revisit a cookie setter or warm up an isolated store.
        store.change { state in
            state.switchSpace(a.id)
            _ = state.open(URL(string: "about:blank")!)
        }
    }
}

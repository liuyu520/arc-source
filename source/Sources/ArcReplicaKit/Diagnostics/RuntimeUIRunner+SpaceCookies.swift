import ArcReplicaCore
import SwiftUI
import WebKit

extension RuntimeUIRunner {
    static func checkSpaceCookies(
        store: BrowserStore, window: NSWindow, output: URL, record: (ArcVerificationCheck) -> Void
    ) async throws {
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        let address = "http://127.0.0.1:\(port)"
        let a = store.state.currentSpace
        guard let root = window.contentView,
            let b = store.state.spaces.first(where: { $0.id != a.id && $0.profileID == a.profileID }),
            let site = SpaceCookieSite(address),
            let id = store.open(address + "/space-cookie"), let tab = store.tab(id),
            let first = store.controller(tab) as? WebController,
            let second = store.makeTransientController(profileID: a.profileID, websiteSpace: b.id) as? WebController
        else { throw StateError.invalid("Missing Space cookie check fixture") }
        defer { second.dispose() }
        for page in [first, second] {
            page.renderView.frame = root.bounds
            root.addSubview(page.renderView)
        }
        guard await IntegrationRunner.waitFor({ first.web.url?.path == "/space-cookie" && !first.web.isLoading })
        else { throw StateError.invalid("Loopback website did not load") }
        check("An unconfigured server uses shared Profile storage",
            first.isolatedSpace == nil && !store.isolatesWebsite(URL(string: address)!, profileID: a.profileID))

        let settings = NSHostingView(rootView: Form { ProfileSettings(store: store) }.formStyle(.grouped))
        settings.frame = NSRect(x: 0, y: 0, width: 636, height: 480)
        root.addSubview(settings)
        settings.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(250))
        settings.layoutSubtreeIfNeeded()
        guard let image = settings.bitmapImageRepForCachingDisplay(in: settings.bounds) else {
            throw StateError.invalid("Cannot render Profile settings")
        }
        settings.cacheDisplay(in: settings.bounds, to: image)
        let data = image.representation(using: .png, properties: [:])
        try data?.write(to: output.deletingLastPathComponent().appendingPathComponent("profile.png"))
        var layout = ArcVerificationCheck(name: "Profile settings render without presenting a window",
            passed: data != nil && !window.isVisible)
        layout.artifacts = data == nil ? [] : ["profile.png"]
        record(layout)
        settings.removeFromSuperview()

        func visit(_ path: String, on page: WebController) async throws -> String? {
            try await IntegrationRunner.navigation(page) { page.load(address + path) }
            return try await page.web.evaluateJavaScript("document.body.textContent.trim()") as? String
        }
        let renewal = store.loginSites(a.profileID)
        var otherProfile = UUID()
        store.change { state in
            otherProfile = state.addProfile(name: "Control")
        }
        let sites = store.state.defaultProfile.effectiveSpaceCookieSites + [site]
        try await IntegrationRunner.navigation(first) { store.setSpaceCookieSites(sites, for: a.profileID) }
        func isolated(_ url: String) -> Bool {
            store.isolatesWebsite(URL(string: url)!, profileID: a.profileID)
        }
        check("The configured server matches only its scheme and actual host, regardless of port",
            isolated(site.address) && isolated("http://user@\(site.host)/path")
                && !isolated("https://\(site.host)/path") && !isolated("\(site.address).example/path")
                && !isolated("\(site.address)@localhost/path"))
        check("Adding a site switches the open tab to its Space and prevents reuse elsewhere",
            first.isolatedSpace == a.id && !first.web.configuration.websiteDataStore.isPersistent
                && store.openPlan(for: URL(string: tab.url)!, from: b.id).tabID == nil)
        let disk = try await store.saveNow() ? store.repository.load() : nil
        check("The active Profile saves isolation separately from renewal",
            disk?.profiles.first(where: { $0.id == a.profileID })?.spaceCookieSites == sites
                && store.loginSites(a.profileID) == renewal)
        check("The same URL remains shared in a different Profile",
            !store.isolatesWebsite(URL(string: address)!, profileID: otherProfile))
        _ = try await visit("/space-login", on: first)
        check("The server receives Space A's HttpOnly cookie", try await visit("/space-cookie", on: first) == "a")
        let other = try await visit("/space-cookie", on: second)
        check("The same URL in Space B sends no account cookie", other == "none" && second.isolatedSpace == b.id)
        try await IntegrationRunner.navigation(first) { store.setSpaceCookieSites([], for: a.profileID) }
        check("Removing the rules switches both existing pages back to shared storage",
            first.isolatedSpace == nil && second.isolatedSpace == nil
                && first.web.configuration.websiteDataStore === second.web.configuration.websiteDataStore)
        let cleared = try await store.saveNow() ? store.repository.load() : nil
        check("An explicitly empty list survives saving", cleared?.defaultProfile.spaceCookieSites == [])
        try await IntegrationRunner.navigation(first) { store.undoSettingsChange() }
        let restored = try await visit("/space-cookie", on: first)
        check("Undo restores the original account without copying or clearing cookies",
            restored == "a" && first.isolatedSpace == a.id && second.isolatedSpace == b.id)
    }
}

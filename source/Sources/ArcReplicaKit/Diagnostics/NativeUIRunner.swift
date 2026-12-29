import AppKit
import ArcReplicaCore
import Foundation

@MainActor enum NativeUIRunner {
    static func wait(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<400 {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 25_000_000)
        }
        return condition()
    }
    static func run(
        store: BrowserStore, window: NSWindow, engine: NativeBrowserEngine, fixture: URL, output: URL
    ) async {
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ passed: Bool) { checks.append(.init(name: name, passed: passed)) }
        do {
            let firstProfile = store.state.profiles.first!
            let firstSpace = store.state.currentSpaceID
            store.open(fixture.appendingPathComponent("one").absoluteString)
            let first = store.selectedTab!
            let page = store.controller(first)
            let initialReady = await wait { page.title == "ArcCore Native Fixture" && !page.loading }
            check(
                "ArcCore renders inside the formal workspace",
                initialReady && page.renderView.window === window)
            check("Formal workspace uses a native adapter", page is NativeSession)
            check(
                "Native profile persists the synthetic cookie",
                try await engine.hasCookie("arc_replica_native_fixture", profile: firstProfile))
            page.load(fixture.appendingPathComponent("two").absoluteString)
            check(
                "Native navigation updates title and URL",
                await wait {
                    page.title == "ArcCore Native Fixture Two" && page.url?.path == "/two" && !page.loading
                })
            check("Native adapter reports back navigation", page.canBack)
            page.goBack()
            check(
                "Native back navigation preserves the session",
                await wait { page.url?.path == "/one" && !page.loading && page.canForward })
            page.goForward()
            check(
                "Native forward navigation preserves the session",
                await wait { page.url?.path == "/two" && !page.loading })
            page.pageZoom = 1.25
            check("Native zoom uses the recovered adapter API", abs(page.pageZoom - 1.25) < 0.01)
            page.pageZoom = 1

            if CommandLine.arguments.contains("--check-navigation-extension") {
                page.load(fixture.appendingPathComponent("extension-navigation").absoluteString)
                check(
                    "A Chromium extension subscribed to onTabReplaced and received onCompleted for the login form",
                    await wait {
                        page.url?.path == "/extension-navigation"
                            && page.title == "ArcCore extension observed login form navigation"
                            && !page.loading
                    })
            }

            var secondProfileID = UUID()
            store.change { state in
                secondProfileID = state.addProfile(name: "Synthetic Native B")
                state.addSpace(title: "Native B", profileID: secondProfileID)
            }
            let secondProfile = store.state.profiles.first { $0.id == secondProfileID }!
            check(
                "New native profile starts without the first profile cookie",
                try await !engine.hasCookie("arc_replica_native_fixture", profile: secondProfile))
            store.open(fixture.appendingPathComponent("one").absoluteString)
            let second = store.selectedTab!
            let secondPage = store.controller(second)
            check(
                "Second native profile renders independently",
                await wait { secondPage.title == "ArcCore Native Fixture" && !secondPage.loading })
            check(
                "Native profile contexts use distinct directories",
                try await engine.directory(for: firstProfile) != engine.directory(for: secondProfile))
            store.change {
                $0.switchSpace(firstSpace)
                $0.select(first.id)
            }
            check("Switching native profiles retains the original page", store.controller(first) === page)
            check(
                "Native pages and domain state use matching Profile IDs",
                page.profileID == firstProfile.id && secondPage.profileID == secondProfileID)
            check("Native UI session flushes the current model", await store.saveNow())
            check("Native UI model survives disk reload", try store.repository.load() == store.state)
        } catch {
            check("Native UI exception: \((error as NSError).domain) / \((error as NSError).code)", false)
        }
        try? ArcVerificationReport(checks: checks).write(to: output)
    }
}

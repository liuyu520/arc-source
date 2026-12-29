import AppKit
import ArcReplicaCore
import Foundation
import WebKit

@MainActor enum DownloadUIRunner {
    private static func checkHTTPLinks(
        _ page: WebController, store: BrowserStore, directory: URL, check: (String, Bool) -> Void
    ) async throws {
        let source = page.url
        let archive = directory.appendingPathComponent("toolkit.zip")
        let emptyZIP = Data([0x50, 0x4b, 0x05, 0x06] + [UInt8](repeating: 0, count: 18))
        for (link, modifiers) in [("signed", NSEvent.ModifierFlags()), ("command", .command)] {
            try await IntegrationRunner.clickElement(link, in: page, modifiers: modifiers)
            let downloaded = await IntegrationRunner.waitFor {
                (try? Data(contentsOf: archive)) == emptyZIP && store.selectedTab?.id == page.id
            }
            check("The \(link) link follows an authenticated signed redirect and saves the ZIP", downloaded)
            if FileManager.default.fileExists(atPath: archive.path) {
                try FileManager.default.removeItem(at: archive)
            }
            if store.selectedTab?.id != page.id { store.select(page.id) }
        }

        store.change { $0.setLocation(page.id, .pinned) }
        let destinationProvider = store.downloadCoordinator.destinationProvider
        defer {
            store.peek = nil
            store.change { $0.setLocation(page.id, .today) }
            store.downloadCoordinator.destinationProvider = destinationProvider
        }
        for link in ["peek", "noreferrer"] {
            try await IntegrationRunner.clickElement(link, in: page)
            let file = directory.appendingPathComponent("\(link).txt")
            let downloaded = await IntegrationRunner.waitFor {
                (try? Data(contentsOf: file)) == Data(link.utf8)
            }
            check("Pinned cross-host download respects the \(link) link's referrer policy", downloaded)
            let dismissed = await IntegrationRunner.waitFor { store.peek == nil }
            check(
                "The \(link) attachment leaves its pinned page visible",
                downloaded && dismissed && store.selectedTab?.id == page.id && page.url == source
                    && page.failure == nil)
            store.peek = nil
        }
        try await IntegrationRunner.clickElement("preview", in: page)
        let displayed = await IntegrationRunner.waitFor {
            guard let id = store.peek?.id,
                let preview = store.transientControllers[id]?.value as? WebController
            else {
                return false
            }
            return preview.web.title == "Download links" && !preview.web.isLoading
        }
        check("A cross-host HTML link opens a usable Peek", displayed)
        if displayed, let id = store.peek?.id,
            let preview = store.transientControllers[id]?.value as? WebController
        {
            let file = directory.appendingPathComponent("from-preview.txt")
            store.downloadCoordinator.destinationProvider = { _, _, complete in complete(file) }
            try await IntegrationRunner.clickElement("attachment", in: preview)
            let saved = await IntegrationRunner.waitFor {
                (try? Data(contentsOf: file)) == Data("attachment".utf8)
            }
            check(
                "A download from an already displayed Peek keeps that page open",
                saved && store.peek?.id == id && preview.failure == nil)
        }
    }

    private static func checkPageLinks(
        _ page: WebController, store: BrowserStore, window: NSWindow, directory: URL,
        check: (String, Bool) -> Void
    ) async throws {
        let source = page.url
        store.downloadCoordinator.destinationProvider = { _, filename, completion in
            completion(directory.appendingPathComponent(filename))
        }
        for (link, filename, contents) in [
            ("blob", "generated.txt", "generated"), ("data", "embedded.txt", "embedded"),
            ("attribute", "explicit.txt", "inline"),
            ("attachment", "attached.txt", "attachment"), ("new-attachment", "child.txt", "attachment"),
        ] {
            let file = directory.appendingPathComponent(filename)
            try await IntegrationRunner.clickElement(link, in: page)
            let saved = await IntegrationRunner.waitFor {
                store.state.downloadRecords?.contains {
                    $0.filename == filename && $0.status == .completed && $0.profileID == page.profileID
                } == true
            }
            let record = store.state.downloadRecords?.first { $0.filename == filename }
            let temporaryLink = link == "blob" || link == "data"
            check(
                "Clicking the \(link) link saves the exact bytes with the suggested filename",
                saved && (try? Data(contentsOf: file)) == Data(contents.utf8)
                    && (record?.sourceURL == nil) == temporaryLink)
            check(
                "The \(link) download keeps the source page usable",
                page.url == source && store.selectedTab?.id == page.id && page.failure == nil)
            if page.url != source, let source {
                try await IntegrationRunner.navigation(page) { page.load(source.absoluteString) }
            }
            if store.selectedTab?.id != page.id { store.select(page.id) }
        }
        try await checkHTTPLinks(page, store: store, directory: directory, check: check)
        if let record = store.state.downloadRecords?.first(where: { $0.filename == "explicit.txt" }) {
            let retry = directory.appendingPathComponent("retry.txt")
            store.downloadCoordinator.destinationProvider = { _, _, complete in complete(retry) }
            store.downloadCoordinator.retry(record.id)
            let saved = await IntegrationRunner.waitFor {
                (try? Data(contentsOf: retry)) == Data("inline".utf8)
            }
            check("Retry saves a displayable file originally downloaded by its link attribute", saved)
        }
        for (link, path) in [("deferred", "/two"), ("post", "/posted-link")] {
            try await IntegrationRunner.clickElement(link, in: page)
            let loaded = await IntegrationRunner.waitFor {
                guard let child = store.cachedActiveController as? WebController else { return false }
                return child !== page && child.web.url?.path == path && !child.web.isLoading
            }
            let child = store.cachedActiveController as? WebController
            let posted = try? await child?.web.evaluateJavaScript(
                "document.body.textContent.includes('item=fixture')")
            let correctBody = link != "post" || posted as? Bool == true
            check("A \(link) link loads the original request in a child tab", loaded && correctBody)
            if let child, child !== page {
                if link == "deferred" {
                    let tabCount = store.state.tabs.count
                    store.select(page.id)
                    try await IntegrationRunner.clickElement("existing", in: page)
                    let reused = await IntegrationRunner.waitFor { store.selectedTab?.id == child.id }
                    check(
                        "An ordinary new-tab link still reuses its open tab",
                        reused && store.state.tabs.count == tabCount)
                }
                try await child.web.evaluateJavaScript("window.close()")
                let closed = await IntegrationRunner.waitFor { store.tab(child.id) == nil }
                check(
                    "Closing the \(link) child returns to its opener",
                    closed && store.selectedTab?.id == page.id)
            }
            if store.selectedTab?.id != page.id { store.select(page.id) }
        }
        try await IntegrationRunner.clickElement("unresolved", in: page)
        let explained = await IntegrationRunner.waitFor { store.message?.contains("sandbox:") == true }
        check(
            "An unresolved page link gives feedback and keeps the document", explained && page.url == source)
        guard
            await IntegrationRunner.waitFor({
                window.attachedSheet.flatMap { RuntimeUIRunner.control("好", role: .button, in: $0) } != nil
            }), window.attachedSheet != nil
        else {
            throw StateError.invalid("The unresolved link alert did not appear")
        }
        guard await RuntimeUIRunner.dismissSheet("好", in: window, cleared: { store.message == nil }) else {
            throw StateError.invalid("The unresolved link alert stayed open after pressing OK")
        }
    }

    static func wait(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<600 {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 25_000_000)
        }
        return condition()
    }
    static func run(store: BrowserStore, window: NSWindow, fixture: URL, output: URL) async {
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ passed: Bool) { checks.append(.init(name: name, passed: passed)) }
        func finish() async {
            let probe =
                checks.contains(where: { !$0.passed })
                ? await InterfaceProbe.snapshot(store: store, window: window) : nil
            try? VerificationFiles.write(checks, to: output, probe: probe)
        }
        if CommandLine.arguments.contains("--resume-after-quit") {
            do {
                guard let records = store.state.downloadRecords, records.count == 1,
                    let record = records.first,
                    record.status == .paused, record.profileID == store.state.currentSpace.profileID,
                    let path = record.destination,
                    URL(fileURLWithPath: path).standardizedFileURL.path.hasPrefix(
                        store.repository.file.deletingLastPathComponent().standardizedFileURL.path + "/")
                else { throw StateError.invalid("Relaunch did not restore the paused fixture download") }
                store.downloadCoordinator.destinationProvider = { _, _, completion in
                    completion(URL(fileURLWithPath: path))
                }
                guard store.perform(.downloads),
                    await IntegrationRunner.waitFor({ window.attachedSheet != nil }),
                    let sheet = window.attachedSheet, await RuntimeUIRunner.press("继续", in: sheet)
                else { throw StateError.invalid("Could not press Continue in the restored downloads list") }
                let completed = await wait { store.state.downloadRecords?.first?.status == .completed }
                check("Continue in a fresh app process completes the restored download", completed)
                if completed {
                    check(
                        "The restored download keeps its identity and destination",
                        store.state.downloadRecords?.first?.id == record.id
                            && store.state.downloadRecords?.first?.destination == path)
                }
                let dismissed = await RuntimeUIRunner.press("完成", in: sheet)
                let closed = await IntegrationRunner.waitFor { window.attachedSheet == nil }
                check("The downloads sheet closes before the app quits", dismissed && closed)
            } catch { check(error.localizedDescription, false) }
            await finish()
            return
        }
        let automaticShutdown = CommandLine.arguments.contains("--download-shutdown-test")
        let directory = store.repository.file.deletingLastPathComponent().appendingPathComponent(
            "arc-download-check-\(UUID())")
        defer { if !automaticShutdown { try? FileManager.default.removeItem(at: directory) } }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = directory.appendingPathComponent("fixture.bin")
            store.change { state in
                let id = state.addProfile(name: "Download A")
                state.addSpace(title: "Download A", profileID: id)
            }
            let profile = store.state.currentSpace.profileID
            guard let token = ProcessInfo.processInfo.environment["ARC_REPLICA_DOWNLOAD_TOKEN"] else {
                throw StateError.invalid("Missing local download fixture identity")
            }
            let cookie = HTTPCookie(properties: [
                .domain: "127.0.0.1", .path: "/", .name: "arc_replica_download_profile", .value: token,
                .expires: Date().addingTimeInterval(3600),
            ])!
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                store.dataStore(profile).httpCookieStore.setCookie(cookie) { continuation.resume() }
            }
            store.open(fixture.appendingPathComponent("download-links").absoluteString)
            let tab = store.selectedTab!
            let session = store.controller(tab) as! WebController
            guard await wait({ session.web.title == "Download links" && !session.web.isLoading }) else {
                throw StateError.invalid("Download links did not load")
            }
            if !automaticShutdown {
                try await checkPageLinks(
                    session, store: store, window: window, directory: directory, check: check)
            }
            store.downloadCoordinator.destinationProvider = { _, _, completion in completion(destination) }
            try await IntegrationRunner.clickElement("stream", in: session)
            let started = await wait {
                !store.downloadCoordinator.activeIDs.isEmpty
                    && store.downloadCoordinator.fractions.values.contains { $0 > 0 }
            }
            check("Real HTTP download starts in the source profile", started)
            guard started, let id = store.downloadCoordinator.activeIDs.first else {
                throw StateError.invalid("Download did not start")
            }
            if automaticShutdown {
                await finish()
                return
            }
            let beforeClose = store.downloadCoordinator.fractions[id] ?? 0
            store.close(tab.id)
            let continued = await wait { (store.downloadCoordinator.fractions[id] ?? 0) > beforeClose }
            check("Transfer continues after its source tab is disposed", session.isDisposed && continued)
            store.downloadCoordinator.pause(id)
            let paused = await wait { store.state.downloadRecords?.first { $0.id == id }?.status == .paused }
            check("Pause produces resumable transfer data", paused)
            guard paused else { throw StateError.invalid("Server-supported resume data missing") }
            await store.saveNow()
            let saved = try store.repository.load()!
            check(
                "Resume data survives private session serialization",
                saved.downloadRecords?.first { $0.id == id }?.resumeData?.isEmpty == false)
            let permissions =
                try FileManager.default.attributesOfItem(atPath: store.repository.file.path)[
                    .posixPermissions] as? Int
            check("Sensitive resume metadata stays in a private file", permissions == 0o600)

            store.dispose()
            let reopened = BrowserStore(file: store.repository.file)
            var otherProfile = UUID()
            reopened.change { state in
                otherProfile = state.addProfile(name: "Download B")
                state.addSpace(title: "Download B", profileID: otherProfile)
            }
            reopened.downloadCoordinator.destinationProvider = { _, _, completion in completion(destination) }
            reopened.downloadCoordinator.resume(id)
            let completed = await wait {
                reopened.state.downloadRecords?.first { $0.id == id }?.status == .completed
            }
            check("Reopened coordinator resumes the paused transfer", completed)
            check(
                "Resume uses its saved source profile after a Space switch",
                reopened.state.currentSpace.profileID == otherProfile
                    && reopened.state.downloadRecords?.first { $0.id == id }?.profileID == profile)
            if completed {
                let expected = Data((0..<(1024 * 1024)).map { UInt8(truncatingIfNeeded: $0) })
                check(
                    "Range resume reconstructs exact file bytes",
                    try Data(contentsOf: destination) == expected)
            }
            check(
                "Completed transfer releases its runtime task", reopened.downloadCoordinator.activeIDs.isEmpty
            )
            let secondDestination = directory.appendingPathComponent("second.bin")
            reopened.downloadCoordinator.destinationProvider = { _, _, completion in
                completion(secondDestination)
            }
            reopened.downloadCoordinator.retry(id)
            let retryStarted = await wait {
                reopened.downloadCoordinator.activeIDs.contains(id)
                    && (reopened.downloadCoordinator.fractions[id] ?? 0) > 0
            }
            check("Retry starts a new authenticated transfer", retryStarted)
            let shutdownSaved = await withCheckedContinuation { continuation in
                reopened.prepareForTermination { continuation.resume(returning: $0) }
            }
            check("Shutdown waits for a recoverable transfer snapshot", shutdownSaved)
            let interrupted = try reopened.repository.load()?.downloadRecords?.first { $0.id == id }
            check(
                "Shutdown preserves server-supported resume data",
                interrupted?.status == .paused && interrupted?.resumeData?.isEmpty == false)
            await reopened.saveNow()
            // The app delegate still owns the first store in this in-process restart check.
            store.state = reopened.state
            await store.saveNow()
            reopened.dispose()
        } catch { check("Download check exception: \(error.localizedDescription)", false) }
        await finish()
    }
}

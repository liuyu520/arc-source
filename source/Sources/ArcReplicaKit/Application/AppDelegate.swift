import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI
import UniformTypeIdentifiers
import WebKit

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    let store: BrowserStore
    init(engine: BrowserEngine? = nil) {
        if ArcReplicaApplication.checkingHeadlessRuntime {
            store = BrowserStore(primaryDataStore: { _ in .nonPersistent() })
        } else if CookieLifetimeCheck.fixture != nil {
            store = BrowserStore(
                primaryDataStore: { WKWebsiteDataStore(forIdentifier: $0) },
                cookieDomains: ProfileCookieLifetime.loginDomains.union(["127.0.0.1"]))
        } else if WebExtensionUIRunner.fixture != nil {
            store = BrowserStore(primaryDataStore: { WKWebsiteDataStore(forIdentifier: $0) })
        } else {
            store = BrowserStore(engine: engine)
        }
        super.init()
        // Start the saved page while AppKit sets up the main menu and window. The import
        // diagnostic replaces the workspace at launch. Native pages attach to a window.
        if !CommandLine.arguments.contains("--arc-import-test") { store.prepareSelectedPage() }
    }
    var window: NSWindow!
    let littleWindows = LittleWindowCoordinator()
    private let littleHotKey = LittleArcHotKey()
    private var pendingExternalURLs: [URL] = []

    private func refreshLittleShortcut() {
        guard !CommandLine.arguments.contains(where: { $0.hasSuffix("-test") }) else { return }
        let shortcut = BrowserCommands.definition(.littleArc).effectiveShortcut(in: store.state)
        store.littleArcShortcutWarning = littleHotKey.configure(store.state.usesGlobalLittleArcShortcut ? shortcut : nil)
    }

    private var inputMonitor: Any?
    var lastSidebarShortcutTime: TimeInterval?
    private var terminationPending = false
    func applicationDidFinishLaunching(_ notification: Notification) {
        CrashLog.note("did-finish-launching")
        let args = CommandLine.arguments
        if args.contains("--arc-import-test") {
            do { store.state = try ArcConfigurationImporter.read().state } catch {
                fputs("Arc import UI preparation failed: \(error.localizedDescription)\n", stderr)
                NSApp.terminate(nil)
                return
            }
        }
        NSApp.appearance = NSAppearance(named: .aqua)
        store.openInLittleArc = { [weak self] request, profile, space in
            guard let self else { return }
            self.littleWindows.open(store: self.store, profileID: profile, websiteSpace: space, request: request)
        }
        store.archiveIdleLittleArcs = { [weak self] now in self?.littleWindows.archiveIdle(now: now) }
        littleHotKey.pressed = { [weak self] in
            guard let self, self.store.canPerform(.littleArc) else { return }
            self.store.perform(.littleArc)
            NSApp.activate(ignoringOtherApps: true)
        }
        store.commandHost = BrowserCommandHost(
            revealMainWindow: { [weak self] in
                if !ArcReplicaApplication.checkingHeadlessRuntime { self?.window?.makeKeyAndOrderFront(nil) }
            },
            openLittleWindow: { [weak self] in self?.showLittle() },
            closeWindow: { NSApp.keyWindow?.close() },
            hasAuxiliaryWindow: { [weak self] in
                guard let self, let key = NSApp.keyWindow else { return false }
                return key !== self.window
            },
            closeAuxiliaryWindow: { [weak self] in
                guard let self, let key = NSApp.keyWindow, key !== self.window else { return false }
                if let little = self.littleWindows.session(for: key) {
                    little.close(little.selected)
                } else {
                    key.close()
                }
                return true
            },
            openPrivateWindow: { [weak self] in self?.showPrivate() })
        store.onCommandsChanged = { [weak self] in
            self?.installMenu()
            self?.refreshLittleShortcut()
        }
        store.onLittleShortcutChanged = { [weak self] in self?.refreshLittleShortcut() }
        installMenu()
        refreshLittleShortcut()
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1240, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        store.workspaceWindow = window
        if ArcReplicaApplication.checkingHeadlessRuntime, let path = ArcReplicaApplication.argument("--runtime-test") {
            // Give background views a host without ordering a window on screen.
            Task {
                await RuntimeUIRunner.run(store: store, delegate: self, output: URL(fileURLWithPath: path))
                NSApp.terminate(nil)
            }
            return
        }
        window.title = AppIdentity.current.displayName
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.minSize = NSSize(width: 920, height: 610)
        window.delegate = self
        window.isReleasedWhenClosed = false
        let workspace = NSHostingView(rootView: WorkspaceView(store: store))
        // The window supplies its frame and minimum size. Measuring the whole sidebar for
        // intrinsic window constraints also lays out offscreen rows on Space changes.
        workspace.sizingOptions = []
        window.contentView = workspace
        inputMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] event in
            guard let self else { return event }
            return self.routeBrowserInput(event)
        }
        window.setFrameAutosaveName("ArcReplica.Main")
        if let raw = store.state.arcImport?.rawPreferences.first(where: {
            $0.key.hasPrefix("NSWindow Frame ") && $0.key.hasSuffix(".mainWindowAutosaveFrame")
        })?.value.string {
            window.setFrame(from: raw)
        } else {
            window.center()
        }
        if store.state.arcImport?.rawDocuments["StorableWindows.json"]?["windows"].array.first?["stayOnTop"]
            .bool == true
        {
            window.level = .floating
        }
        // A background relaunch should restore the workspace without overriding open -g.
        let backgroundLaunch = args.contains("--background") && pendingExternalURLs.isEmpty
        if backgroundLaunch {
            window.orderBack(nil)
        } else if pendingExternalURLs.isEmpty {
            window.makeKeyAndOrderFront(nil)
            store.cachedActiveController?.restorePageFocus()
        } else {
            openExternalURLs(pendingExternalURLs)
            pendingExternalURLs.removeAll()
            if littleWindows.windows.isEmpty && !window.isVisible { window.makeKeyAndOrderFront(nil) }
        }
        if !backgroundLaunch { NSApp.activate(ignoringOtherApps: true) }
        if let fixture = CookieLifetimeCheck.fixture, let i = args.firstIndex(of: "--cookie-lifetime-test"),
            args.indices.contains(i + 2)
        {
            Task {
                await CookieLifetimeCheck.run(
                    store: store, window: self.window, fixture: fixture, stage: args[i + 1],
                    output: URL(fileURLWithPath: args[i + 2]))
                _ = await IntegrationRunner.waitFor { self.window.attachedSheet == nil }
                DispatchQueue.main.async { self.window.performClose(nil) }
            }
        }
        func runCheck(_ flags: String..., action: @escaping @MainActor (URL) async -> Void) {
            guard let path = flags.lazy.compactMap({ ArcReplicaApplication.argument($0) }).first else { return }
            Task {
                await action(URL(fileURLWithPath: path))
                DispatchQueue.main.async { NSApp.terminate(nil) }
            }
        }
        if let fixture = ArcReplicaApplication.argument("--fixture").flatMap(URL.init(string:)) {
            runCheck("--download-test", "--download-shutdown-test") { [self] output in
                await DownloadUIRunner.run(store: store, window: window, fixture: fixture, output: output)
            }
        }
        if let engine = store.engine as? NativeBrowserEngine {
            runCheck("--native-ui-test") { [self] output in
                await NativeUIRunner.run(store: store, window: window, engine: engine,
                                         fixture: engine.fixtureOrigin, output: output)
            }
        }
        if #available(macOS 15.4, *), let fixture = WebExtensionUIRunner.fixture,
            let i = args.firstIndex(of: "--web-extension-test"), args.indices.contains(i + 1)
        {
            Task {
                await WebExtensionUIRunner.run(
                    store: store, window: window, fixture: fixture,
                    output: URL(fileURLWithPath: args[i + 1]))
                DispatchQueue.main.async { self.window.performClose(nil) }
            }
        }
        runCheck("--runtime-test") { [self] output in
            await RuntimeUIRunner.run(store: store, delegate: self, output: output)
        }
        runCheck("--integration-test") { [self] output in
            await IntegrationRunner.run(store: store, window: window, output: output)
        }
        runCheck("--arc-import-test") { [self] output in
            await ArcImportUIRunner.run(store: store, window: window, output: output)
        }
        if let i = args.firstIndex(of: "--offline-import-test"), args.count > i + 1 {
            Task {
                if store.state.arcImport == nil { await store.reimportArc() }
                let report = await store.runOfflineImport()
                var summary = OfflineImportCheckSummary()
                summary.history = report.history
                summary.logins = report.logins
                summary.cookies = report.cookies
                summary.icons = report.icons
                summary.extensions = report.extensions
                summary.boosts = report.boosts
                summary.tabs = store.state.tabs.count
                summary.importedHistory = store.state.arcImport?.importedHistory ?? 0
                summary.archiveRecorded = report.archived
                summary.skipped = report.skipped
                summary.hasOfflineData = store.state.arcImportHasOfflineData
                summary.retryPending = store.state.arcImport?.offlineCopyPending == true
                summary.storedBoosts = store.state.boosts.count
                // The switch that gates the cookie stage, on the real settings sheet. Only a
                // session that inherited Arc lists the 离线数据 section. Left on, as the default
                // takeover leaves it.
                if let appMenu = NSApp.mainMenu?.items.first?.submenu,
                    let settings = appMenu.items.first(where: {
                        $0.representedObject as? String == BrowserCommandID.settings.rawValue
                    })
                {
                    appMenu.performActionForItem(at: appMenu.index(of: settings))
                    let settingsReady = await IntegrationRunner.waitFor { window.attachedSheet != nil }
                    if settingsReady, let sheet = window.attachedSheet {
                        let result = await RuntimeUIRunner.arcCookieSwitchCheck(store: store, sheet: sheet)
                        summary.cookieSwitchInSettings = result.listed
                        summary.cookieButtonDropsCookie = result.buttonDropsCookie
                        summary.offlineImportTitles = result.titles
                    }
                    store.library = nil
                    _ = await IntegrationRunner.waitFor { window.attachedSheet == nil }
                    store.dismissSettingsUndo()
                }
                // Read back after `saveNow` too, so the check covers the persisted session and
                // not only the in-memory value.
                await store.saveNow()
                let saved = try? JSONDecoder().decode(
                    BrowserState.self, from: try Data(contentsOf: store.repository.file))
                summary.persistedRetryPending = saved?.arcImport?.offlineCopyPending == true
                summary.persistedCookieReuse = saved?.arcCookiesReused
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                try? encoder.encode(summary).write(to: URL(fileURLWithPath: args[i + 1]))
                await store.saveNow()
                // Restored pages can hold the main thread in a JavaScript alert, where the
                // AppKit terminate path waits. The session is already on disk, so exit.
                await MainActor.run {
                    CrashLog.markCleanExit()
                    exit(0)
                }
            }
        }
        // First normal launch after inheriting the workspace: bring over data the JSON
        // cannot carry, once, so the original Arc may disappear afterwards. An earlier session
        // that already archived the source without importing, or one whose import threw, is
        // caught too, otherwise the takeover would silently stop at the configuration.
        if !args.contains(where: { $0.hasPrefix("--") && $0.hasSuffix("-test") }),
            store.state.arcImport != nil, !store.state.arcImportHasOfflineData
        {
            Task { await store.runOfflineImport() }
        }
        if let source = ArcReplicaApplication.argument("--arc-source") {
            runCheck("--arc-follow-test") { [self] output in
                await ArcFollowUIRunner.run(
                    store: store, window: window, source: URL(fileURLWithPath: source), output: output)
            }
        }
        if let i = args.firstIndex(of: "--capture"), args.count > i + 1 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [self] in
                if let view = window.contentView,
                    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)
                {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    if let data = rep.representation(using: .png, properties: [:]) {
                        try? data.write(to: URL(fileURLWithPath: args[i + 1]))
                    }
                }
            }
        }
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !terminationPending else { return .terminateLater }
        CrashLog.note("terminate-requested")
        terminationPending = true
        store.prepareForTermination(littleArcs: littleWindows.tabsForQuit, onCookieTimeout: { retry, quit in
            let alert = NSAlert()
            alert.messageText = "会话已保存，Cookie 续期尚未完成"
            alert.informativeText = "标签页和下载状态已保存。直接退出可能使本次登录续期不生效。"
            alert.addButton(withTitle: "直接退出")
            alert.addButton(withTitle: "重试续期")
            if alert.runModal() == .alertSecondButtonReturn { retry() } else { quit() }
        }) { [weak self] saved in
            guard let self else {
                sender.reply(toApplicationShouldTerminate: true)
                return
            }
            if !saved {
                self.terminationPending = false
                self.window?.makeKeyAndOrderFront(nil)
            }
            if let index = CommandLine.arguments.firstIndex(of: "--download-shutdown-test"),
                CommandLine.arguments.indices.contains(index + 1)
            {
                let output = URL(fileURLWithPath: CommandLine.arguments[index + 1])
                if let data = try? Data(contentsOf: output),
                    var report = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
                {
                    var checks = report["checks"] as? [[String: Any]] ?? []
                    checks.append(["name": "Actual app quit waits for the session write", "passed": saved])
                    checks.append([
                        "name": "Actual app quit preserves a resumable download",
                        "passed": self.store.state.downloadRecords?.contains {
                            $0.status == .paused && $0.resumeData?.isEmpty == false
                        } == true,
                    ])
                    report["checks"] = checks
                    report["failed"] = checks.filter { $0["passed"] as? Bool != true }.count
                    report["passed"] = checks.filter { $0["passed"] as? Bool == true }.count
                    if let encoded = try? JSONSerialization.data(
                        withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
                    {
                        try? encoded.write(to: output)
                    }
                }
            }
            if saved {
                self.littleWindows.closeAll()
                self.store.dispose()
            }
            sender.reply(toApplicationShouldTerminate: saved)
        }
        return .terminateLater
    }
    func beginNativeTermination() {
        guard !terminationPending, let engine = store.engine as? NativeBrowserEngine else { return }
        CrashLog.note("native-terminate-requested")
        fputs("NATIVE_HOST_TERMINATION_REQUEST\n", stderr)
        terminationPending = true
        store.prepareForTermination(littleArcs: littleWindows.tabsForQuit) { [weak self] saved in
            guard let self else { return }
            fputs("NATIVE_HOST_SESSION_FLUSHED \(saved)\n", stderr)
            guard saved else {
                self.terminationPending = false
                return
            }
            engine.requestTermination { accepted in
                fputs("NATIVE_HOST_ENGINE_ACCEPTED \(accepted)\n", stderr)
                // ArcCore owns the loop exit after accepting. Re-entering quit/close here is unsafe.
                if !accepted {
                    self.terminationPending = false
                    self.store.cancelTermination()
                } else {
                    CrashLog.markCleanExit()
                }
            }
        }
    }
    func applicationWillTerminate(_ notification: Notification) {
        littleHotKey.unregister()
        if let inputMonitor { NSEvent.removeMonitor(inputMonitor) }
        CrashLog.markCleanExit()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // A transient menu can be the last window in a headless check. The runner exits after writing its report.
        !ArcReplicaApplication.checkingHeadlessRuntime
    }
    private static let documentTypes = Set(
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleDocumentTypes") as? [[String: Any]] ?? [])
            .flatMap { $0["LSItemContentTypes"] as? [String] ?? [] })

    func application(_ application: NSApplication, open urls: [URL]) {
        let links = urls.filter { url in
            guard case .navigation = InputResolver.parse(url.absoluteString) else { return false }
            guard url.isFileURL else { return ["https", "http"].contains(url.scheme?.lowercased() ?? "") }
            guard let file = try? url.resourceValues(forKeys: [.isRegularFileKey, .contentTypeKey]),
                file.isRegularFile == true, let type = file.contentType else { return false }
            return Self.documentTypes.contains(type.identifier)
        }
        // Launch Services may deliver the initial open event before didFinishLaunching installs the host.
        guard window != nil else {
            pendingExternalURLs.append(contentsOf: links)
            return
        }
        openExternalURLs(links)
    }

    private func openExternalURLs(_ urls: [URL]) {
        for url in urls {
            // Finder documents use workspace tabs. Only web links participate in external link routing.
            if store.open(url.absoluteString, external: !url.isFileURL) != nil {
                store.commandHost.revealMainWindow()
            }
        }
    }
    struct OfflineImportCheckSummary: Codable {
        var history = 0
        var logins = 0
        var cookies = 0
        var icons = 0
        var extensions = 0
        var boosts = 0
        var tabs = 0
        var importedHistory = 0
        var archiveRecorded = false
        var skipped: [String] = []
        var hasOfflineData = false
        var retryPending = false
        var storedBoosts = 0
        var persistedRetryPending = false
        /// The「复用原版 Arc 的浏览器 Cookie」switch, on the real settings sheet of this session.
        var cookieSwitchInSettings: Bool?
        var cookieButtonDropsCookie: Bool?
        /// The import button's title while the switch is on and off.
        var offlineImportTitles: [String] = []
        /// The switch value read back from the saved session.
        var persistedCookieReuse: Bool?
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        store.scheduleSave()
        return true
    }
}

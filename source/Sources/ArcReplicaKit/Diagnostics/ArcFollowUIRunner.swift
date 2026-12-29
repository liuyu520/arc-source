import AppKit
import ArcReplicaCore
import Foundation
import WebKit

@MainActor enum ArcFollowUIRunner {
    private final class ReadGate {
        let queue = DispatchQueue(label: "ArcReplica.ConfigurationReadFixture")
        private var suspended = true
        init() { queue.suspend() }
        deinit { if suspended { queue.resume() } }
        func drain() async {
            if suspended {
                suspended = false
                queue.resume()
            }
            await withCheckedContinuation { continuation in
                queue.async { continuation.resume() }
            }
            // Deliver the read's continuation to the main actor before checking for stale effects.
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
    }

    private static func checkConcurrentReads(source: URL) async throws -> [ArcVerificationCheck] {
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ passed: Bool) { checks.append(.init(name: name, passed: passed)) }
        let baseline = try await ArcConfigurationImporter.readVerifiedState(from: source)
        let id = baseline.tabs[0].id
        let directory = source.deletingLastPathComponent().appendingPathComponent("ReadRaces-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func makeStore(_ gate: ReadGate) -> BrowserStore {
            let store = BrowserStore(
                file: directory.appendingPathComponent("\(UUID())/session.json"),
                configurationReader: ArcConfigurationReader(queue: gate.queue))
            store.state = baseline
            return store
        }

        let editingGate = ReadGate()
        let editing = makeStore(editingGate)
        defer { editing.dispose() }
        editing.setArcFollow(true)
        try await Task.sleep(nanoseconds: 50_000_000)
        check("Background source I/O leaves the main actor responsive", editing.isReadingArcConfiguration)
        check(
            "Local edits remain enabled while the source reader is blocked",
            editing.change { $0.renameTab(id, title: "Edited during background read") })
        await editingGate.drain()
        check(
            "Background read merges against the latest local workspace",
            !editing.isReadingArcConfiguration
                && editing.state.tab(id)?.title == "Edited during background read"
                && editing.state.arcFollow?.conflicts.isEmpty == true)
        editing.setArcFollow(false)

        let disabledGate = ReadGate()
        let disabled = makeStore(disabledGate)
        defer { disabled.dispose() }
        disabled.setArcFollow(true)
        try await Task.sleep(nanoseconds: 50_000_000)
        disabled.setArcFollow(false)
        let independent = disabled.state
        await disabledGate.drain()
        check(
            "Disabling following discards an in-flight read",
            !disabled.isReadingArcConfiguration && disabled.state == independent
                && disabled.arcFollowIssue == nil)
        disabled.state.cloudSync = CloudSyncBookmark(enabled: true)
        var cloudState = try ArcConfigurationPolicy.select(.followArc, in: independent)
        cloudState.renameTab(id, title: "Cloud edit")
        disabled.cloudConflict = CloudSyncEnvelope(
            deviceID: UUID(), revision: 1, updatedAt: Date(), state: cloudState)
        disabled.adoptCloudConflict()
        check(
            "Adopting a cloud workspace keeps live Arc sync switched off on this Mac",
            disabled.state.tab(id)?.title == "Cloud edit" && !disabled.state.isArcFollowEnabled
                && disabled.state.cloudSync?.enabled == true)

        let inheritedGate = ReadGate()
        let inherited = makeStore(inheritedGate)
        defer { inherited.dispose() }
        inherited.change { state in
            state.renameTab(id, title: "Before manual inheritance")
            let profile = state.currentSpace.profileID
            state.notes = [LocalNote(profileID: profile, title: "Draft", body: "Fixture text")]
            state.canvases = [
                LocalCanvas(
                    profileID: profile, title: "Sketch",
                    strokes: [CanvasStroke(xs: [0, 1], ys: [1, 0])])
            ]
            state.setShortcutOverride(
                action: "reload", key: "k", modifierMask: NSEvent.ModifierFlags.command.rawValue)
            let index = state.profiles.firstIndex { $0.id == profile }!
            state.profiles[index].siteSearches = [
                SiteSearch(
                    keyword: "find", title: "Fixture", urlTemplate: "https://fixture.test/?q={searchTerms}")
            ]
            state.profiles[index].blocksAdsAndTrackers = true
            state.setMuted(true, for: id)
        }
        let capture = NSImage(size: NSSize(width: 20, height: 12), flipped: false) { rect in
            NSColor.blue.setFill()
            rect.fill()
            return true
        }
        inherited.addTrayImage(capture, title: "Capture")
        let authored = inherited.state
        let inherit = Task { await inherited.reimportArc(from: source) }
        try await Task.sleep(nanoseconds: 50_000_000)
        await inheritedGate.drain()
        await inherit.value
        check(
            "Manual background inheritance keeps the independent configuration policy",
            inherited.state.tab(id)?.title == baseline.tab(id)?.title
                && inherited.state.effectiveArcConfigurationMode == .independent
                && inherited.state.arcFollow?.enabled != true && inherited.message == nil)
        let inheritedSnapshot = try inherited.repository.load()
        let trayImage = inheritedSnapshot?.trayFiles?.first.flatMap {
            NSImage(contentsOf: inherited.trayDirectory.appendingPathComponent($0.filename))
        }
        check(
            "Manual inheritance keeps the saved draft, canvas strokes and readable tray PNG",
            inheritedSnapshot?.notes == authored.notes && inheritedSnapshot?.canvases == authored.canvases
                && inheritedSnapshot?.trayFiles == authored.trayFiles && trayImage != nil)
        check(
            "Manual inheritance keeps the Profile settings, tab mute and command override",
            inheritedSnapshot?.profiles == authored.profiles && inheritedSnapshot?.tab(id)?.isMuted == true
                && inheritedSnapshot?.replicaKeyBindings == authored.replicaKeyBindings)
        check(
            "Manual background inheritance writes a backup before replacing the session",
            inheritedSnapshot == inherited.state
                && FileManager.default.fileExists(
                    atPath: inherited.repository.file
                        .deletingLastPathComponent().appendingPathComponent("Backups").path)
        )

        let disposedGate = ReadGate()
        let disposed = makeStore(disposedGate)
        disposed.setArcFollow(true)
        try await Task.sleep(nanoseconds: 50_000_000)
        let beforeDispose = disposed.state
        disposed.dispose()
        await disposedGate.drain()
        check(
            "Disposed stores reject late source results",
            !disposed.isReadingArcConfiguration && disposed.state == beforeDispose
                && disposed.arcFollowIssue == nil)
        disposed.setArcFollow(false)
        check("Disposed stores reject configuration mode changes", disposed.state == beforeDispose)

        let importingGate = ReadGate()
        let importing = makeStore(importingGate)
        importing.setArcFollow(true)
        try await Task.sleep(nanoseconds: 50_000_000)
        let reimport = Task { await importing.reimportArc(from: source) }
        try await Task.sleep(nanoseconds: 50_000_000)
        check(
            "Manual inheritance supersedes an outstanding source poll",
            importing.isApplyingConfiguration && !importing.isReadingArcConfiguration)
        let beforeImportDispose = importing.state
        importing.dispose()
        await importingGate.drain()
        await reimport.value
        check(
            "Disposal prevents a late manual import from replacing the workspace",
            importing.state == beforeImportDispose && !importing.isApplyingConfiguration
                && importing.message == nil)

        let exitingGate = ReadGate()
        let exiting = makeStore(exitingGate)
        defer { exiting.dispose() }
        exiting.setArcFollow(true)
        try await Task.sleep(nanoseconds: 50_000_000)
        let sealed = exiting.state
        let saved = await withCheckedContinuation { continuation in
            exiting.prepareForTermination { continuation.resume(returning: $0) }
        }
        await exitingGate.drain()
        check(
            "Shutdown flushes without waiting for a blocked source read",
            saved && exiting.isShuttingDown && !exiting.isReadingArcConfiguration)
        let exitSnapshot = try exiting.repository.load()
        check(
            "A late source result cannot replace the sealed exit snapshot",
            exiting.state == sealed && exitSnapshot == sealed)
        return checks
    }

    static func run(store: BrowserStore, window: NSWindow, source: URL, output: URL) async {
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ ok: Bool) { checks.append(.init(name: name, passed: ok)) }
        func wait(_ condition: () -> Bool) async -> Bool {
            for _ in 0..<100 {
                if condition() { return true }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
            return condition()
        }
        do {
            guard source.path.hasPrefix(NSTemporaryDirectory()) else {
                throw StateError.invalid("配置联动测试只接受临时目录")
            }
            store.state = try ArcConfigurationImporter.read(from: source).state
            guard store.state.tabs.count >= 2 else { throw StateError.invalid("联动测试需要两个夹具标签") }
            let first = store.state.tabs[0]
            let second = store.state.tabs[1]
            let file = source.appendingPathComponent("StorableSidebar.json")
            func updated(_ value: JSONValue, _ path: [String], _ replacement: JSONValue) -> JSONValue {
                guard let key = path.first else { return replacement }
                var object = value.object
                object[key] = updated(object[key] ?? .null, Array(path.dropFirst()), replacement)
                return .object(object)
            }
            func changeTitle(_ id: String, _ title: String) throws {
                var document = try JSONValue.read(file)
                var containers = document["sidebar"]["containers"].array
                var global = containers[1].object
                var items = global["items"]!.array
                for i in stride(from: 0, to: items.count, by: 2) where items[i].string == id {
                    items[i + 1] = updated(items[i + 1], ["title"], .string(title))
                }
                global["items"] = .array(items)
                containers[1] = .object(global)
                document = updated(document, ["sidebar", "containers"], .array(containers))
                try JSONEncoder().encode(document).write(to: file, options: .atomic)
            }
            store.setArcFollow(true)
            guard let timer = store.followTimer else { throw StateError.invalid("同步计时器未启动") }
            check("Automatic follow schedules checks every five minutes", timer.timeInterval == 300)
            check("Enabling follow immediately starts a source read", store.isReadingArcConfiguration)
            guard await wait({ !store.isReadingArcConfiguration }) else {
                throw StateError.invalid("首次同步读取未完成")
            }
            store.change { $0.renameTab(first.id, title: "Replica local change") }
            try changeTitle(second.arcID!, "Arc remote change")
            // Advance the real timer in the fixture so the check runs through its scheduled callback.
            timer.fireDate = .now
            let followed = await wait { store.state.tab(second.id)?.title == "Arc remote change" }
            check("Timer automatically follows native source edits", followed)
            check(
                "Automatic follow preserves independent local edits",
                store.state.tab(first.id)?.title == "Replica local change")
            check("Independent edits create no conflict", store.state.arcFollow?.conflicts.isEmpty == true)

            store.change { $0.select(second.id) }
            let localSpace = store.state.currentSpaceID
            let localSelection = store.state.selectedTabs
            let localOrder = store.state.spaces.compactMap(\.arcID)
            guard let otherSpace = store.state.spaces.first(where: { $0.id != localSpace })?.arcID,
                let draft = store.controller(second) as? WebController
            else { throw StateError.invalid("配置联动测试需要第二个 Space 和网页") }
            draft.web.loadHTMLString("<textarea id='draft'></textarea>", baseURL: URL(string: second.url))
            guard await IntegrationRunner.waitForDocument("!!document.getElementById('draft')", in: draft.web)
            else { throw StateError.invalid("未能打开测试表单") }
            _ = try await draft.web.evaluateJavaScript("document.getElementById('draft').value = 'unfinished note'")
            func setting(_ title: String, role: NSAccessibility.Role = .button) -> AnyObject? {
                window.attachedSheet.flatMap { RuntimeUIRunner.control(title, role: role, in: $0) }
            }
            guard store.perform(.settings), await wait({ setting("立即检查")?.isAccessibilityEnabled?() == true })
            else { throw StateError.invalid("设置中找不到立即检查按钮") }
            let nextPoll = timer.fireDate
            try changeTitle(second.arcID!, "Manual update")
            _ = setting("立即检查")?.accessibilityPerformPress?()
            let updatedManually = await wait {
                store.state.tab(second.id)?.title == "Manual update" && setting("已更新。", role: .staticText) != nil
            }
            check("Check Now applies source changes without rescheduling the timer", updatedManually && timer.fireDate == nextPoll)
            let lastPull = store.state.arcFollow?.lastPulledAt
            _ = setting("立即检查")?.accessibilityPerformPress?()
            let unchanged = await wait { setting("本次检查没有新变化。", role: .staticText) != nil }
            check("Check Now reports an unchanged source without another merge", unchanged && store.state.arcFollow?.lastPulledAt == lastPull)

            let windows = source.appendingPathComponent("StorableWindows.json")
            let focused = updated(try JSONValue.read(windows), ["lastFocusedSpaceID"], .string(otherSpace))
            try JSONEncoder().encode(focused).write(to: windows, options: .atomic)
            try changeTitle(first.arcID!, "Arc conflicting change")
            timer.fireDate = .now
            let conflicted = await wait { store.state.arcFollow?.conflicts.isEmpty == false }
            check("Concurrent same-field edits surface a conflict", conflicted)
            check(
                "Conflict keeps the local value before resolution",
                store.state.tab(first.id)?.title == "Replica local change")
            try await Task.sleep(nanoseconds: 500_000_000)
            let before =
                try FileManager.default.attributesOfItem(atPath: store.repository.file.path)[
                    .modificationDate] as? Date
            store.pullArcConfiguration()
            let checkedPending = await wait { !store.isReadingArcConfiguration }
            // Allow any debounced session write from this poll to reach disk.
            try await Task.sleep(nanoseconds: 500_000_000)
            let after =
                try FileManager.default.attributesOfItem(atPath: store.repository.file.path)[
                    .modificationDate] as? Date
            check("Unchanged pending conflict does not rewrite the session", checkedPending && before == after)
            guard let accept = setting("采用原 Arc 的冲突项") else { throw StateError.invalid("采用冲突按钮缺失") }
            _ = accept.accessibilityPerformPress?()
            let resolved = await wait { store.state.arcFollow?.conflicts.isEmpty == true && !store.isApplyingConfiguration }
            check(
                "Native UI conflict resolution adopts Arc value",
                resolved && store.state.tab(first.id)?.title == "Arc conflicting change")
            func draftSurvived() async throws -> Bool {
                guard store.state.currentSpaceID == localSpace, store.state.selectedTabs == localSelection,
                    let selected = store.selectedTab, store.controller(selected) === draft, !draft.isDisposed
                else { return false }
                return try await draft.web.evaluateJavaScript("document.getElementById('draft')?.value") as? String == "unfinished note"
            }
            check("Accepting an Arc title keeps the active Space and live form draft", try await draftSurvived())
            store.change { $0.renameTab(first.id, title: "Keep local title") }
            try changeTitle(first.arcID!, "Second conflict")
            _ = setting("立即检查")?.accessibilityPerformPress?()
            guard await wait({ setting("保留复刻版的冲突项") != nil }) else { throw StateError.invalid("保留冲突按钮缺失") }
            _ = setting("保留复刻版的冲突项")?.accessibilityPerformPress?()
            let kept = await wait { store.state.arcFollow?.conflicts.isEmpty == true && !store.isApplyingConfiguration }
            let keptDraft = try await draftSurvived()
            check("Keeping a local title also preserves the live form draft", kept && keptDraft && store.state.tab(first.id)?.title == "Keep local title")
            check(
                "Conflict resolution makes a recoverable backup",
                FileManager.default.fileExists(
                    atPath: store.repository.file.deletingLastPathComponent().appendingPathComponent(
                        "Backups"
                    ).path))
            func syncSwitch() -> AnyObject? {
                setting("与原版 Arc 实时同步", role: .checkBox)
            }
            _ = syncSwitch()?.accessibilityPerformPress?()
            let stopped = await wait { !store.state.isArcFollowEnabled }
            check("The Settings switch turns off live Arc sync", stopped && !timer.isValid && store.followTimer == nil)
            check("Independent mode hides Check Now", await wait { setting("立即检查") == nil })
            let newOrder = Array(localOrder.reversed())
            let reordered = updated(
                try JSONValue.read(file), ["firebaseSyncState", "syncData", "orderedSpaceIDs", "value"],
                .array(newOrder.map(JSONValue.string)))
            try JSONEncoder().encode(reordered).write(to: file, options: .atomic)
            try changeTitle(second.arcID!, "Arc resumed change")
            check(
                "Disabled following leaves the local workspace alone",
                store.state.tab(second.id)?.title == "Manual update"
                    && store.state.currentSpaceID == localSpace && store.state.selectedTabs == localSelection
                    && store.state.spaces.compactMap(\.arcID) == localOrder)
            _ = syncSwitch()?.accessibilityPerformPress?()
            let resumed = await wait { store.state.tab(second.id)?.title == "Arc resumed change" }
            check(
                "Re-enabling in Settings follows Arc edits and reordering without changing the selected Space or tab",
                resumed && store.state.isArcFollowEnabled
                    && store.state.currentSpaceID == localSpace && store.state.selectedTabs == localSelection
                    && store.state.spaces.compactMap(\.arcID) == newOrder)
            store.library = nil
            let valid = try Data(contentsOf: file)
            try Data("{".utf8).write(to: file, options: .atomic)
            store.followTimer?.fireDate = .now
            let failed = await wait { store.arcFollowIssue != nil }
            check("Malformed source reports a non-destructive error", failed && store.state.tabs.count == 2)
            try valid.write(to: file, options: .atomic)
            store.followTimer?.fireDate = .now
            let recovered = await wait { store.arcFollowIssue == nil }
            check("Source recovery clears its transient error", recovered)
            store.setArcFollow(false)
            await store.saveNow()
            check(
                "Following state survives session reload",
                try store.repository.load()?.arcFollow == store.state.arcFollow)
            let reopened = BrowserStore(file: store.repository.file)
            defer { reopened.dispose() }
            check(
                "Saved independent choice disables following on restart",
                reopened.state.effectiveArcConfigurationMode == .independent
                    && reopened.state.arcFollow?.enabled == false)
            let previousTitle = reopened.state.tab(first.id)?.title
            try changeTitle(first.arcID!, "Arc changed after independent import")
            reopened.pullArcConfiguration(force: true)
            check(
                "Independent session ignores later source changes",
                reopened.state.tab(first.id)?.title == previousTitle)
            let sourceBeforeLocalEdit = try Data(contentsOf: file)
            reopened.change { $0.renameTab(first.id, title: "Independent local edit") }
            await reopened.saveNow()
            check(
                "Independent edits leave source data unchanged",
                try Data(contentsOf: file) == sourceBeforeLocalEdit)
            check(
                "Follow validation performs no website navigation",
                ProcessInfo.processInfo.environment["ARC_REPLICA_DISABLE_NETWORK"] == "1")
            let reader = ArcConfigurationReader.shared
            let baseline = try await reader.readVerifiedState(from: source)
            let reference = baseline.arcImport!.fingerprints
            if case .unchanged = try await reader.readUpdate(from: source, referenceFingerprints: reference) {
                check("Unchanged source skips decoding and merge", true)
            } else {
                check("Unchanged source skips decoding and merge", false)
            }
            let optional = source.appendingPathComponent("StorableKeyBindings.json")
            try Data("{\"version\":1}".utf8).write(to: optional, options: .atomic)
            var newReference: [String: String] = [:]
            if case .updated(let incoming) = try await reader.readUpdate(
                from: source, referenceFingerprints: reference)
            {
                newReference = incoming.arcImport!.fingerprints
                check(
                    "Following detects newly created optional configuration files",
                    newReference["StorableKeyBindings.json"] != nil)
            } else {
                check("Following detects newly created optional configuration files", false)
            }
            try FileManager.default.removeItem(at: optional)
            if case .updated(let incoming) = try await reader.readUpdate(
                from: source, referenceFingerprints: newReference)
            {
                check(
                    "Following detects removal of optional configuration files",
                    incoming.arcImport?.fingerprints["StorableKeyBindings.json"] == nil)
            } else {
                check("Following detects removal of optional configuration files", false)
            }
            checks += try await checkConcurrentReads(source: source)
        } catch {
            checks.append(.init(name: "Follow UI exception: \(error.localizedDescription)", passed: false))
        }
        store.library = nil
        _ = await IntegrationRunner.waitFor { window.attachedSheet == nil }
        try? ArcVerificationReport(checks: checks).write(to: output)
    }
}

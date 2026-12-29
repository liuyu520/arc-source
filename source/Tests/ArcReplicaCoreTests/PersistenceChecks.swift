import ArcReplicaCore
import Foundation

private final class WriteObservations: @unchecked Sendable {
    private let lock = NSLock()
    private var attempts = 0
    private var mainThread = false
    func record() {
        lock.lock()
        defer { lock.unlock() }
        attempts += 1
        mainThread = mainThread || Thread.isMainThread
    }
    var result: (Int, Bool) {
        lock.lock()
        defer { lock.unlock() }
        return (attempts, mainThread)
    }
}

func runCloudSyncChecks() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
        UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    var local = BrowserState.fresh()
    let device = UUID()
    local.cloudSync = CloudSyncBookmark(
        enabled: true, deviceID: device, revision: 1, updatedAt: Date(timeIntervalSince1970: 1_700_000_000))
    try CloudSessionSync.push(local, to: directory)
    let pulled = try CloudSessionSync.pull(from: directory)
    check(
        "Cloud snapshot round trip",
        pulled?.revision == 1 && pulled?.deviceID == device && pulled?.state.cloudSync?.deviceID == device)
    let cursor = CloudSyncCursor(
        lastPushedRevision: 1, lastSeenRemoteRevision: 1, lastSeenRemoteDeviceID: local.cloudSync?.deviceID)
    check(
        "Cloud echo is ignored",
        CloudSessionSync.decide(local: local, remote: pulled, cursor: cursor) == .none)
    var remoteState = local
    remoteState.cloudSync?.revision = 2
    remoteState.sidebarVisible.toggle()
    let remote = CloudSyncEnvelope(
        deviceID: UUID(), revision: 2, updatedAt: Date(), state: remoteState)
    check(
        "Cloud adopts untouched remote",
        CloudSessionSync.decide(local: local, remote: remote, cursor: cursor) == .adopt(remote))
    local.cloudSync?.revision = 2
    check(
        "Cloud keeps both sides when each changed",
        CloudSessionSync.decide(local: local, remote: remote, cursor: cursor) == .conflict(remote))
    let adopted = CloudSessionSync.adopt(remote, keeping: local.cloudSync!.deviceID, enabled: true)
    check(
        "Cloud adopt keeps this device",
        adopted.sidebarVisible == remoteState.sidebarVisible
            && adopted.cloudSync?.deviceID == local.cloudSync?.deviceID
            && adopted.cloudSync?.revision == 2)
    let cursorFile = directory.appendingPathComponent("cursor.json")
    try CloudSessionSync.saveCursor(cursor, to: cursorFile)
    let permissions =
        try FileManager.default.attributesOfItem(atPath: cursorFile.path)[.posixPermissions] as? Int
    check(
        "Cloud cursor stays private",
        permissions == 0o600 && CloudSessionSync.loadCursor(from: cursorFile) == cursor)
}

func runPersistenceChecks() async throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("arc-persistence-\(UUID())")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("session.json")
    let repository = StateRepository(file: file)
    let persistence = SessionPersistence(file: file, delay: 60)
    let observations = WriteObservations()
    var state = BrowserState.fresh()
    for index in 0..<100 {
        state.spaces[0].title = "Revision \(index)"
        persistence.schedule(state) { _ in observations.record() }
    }
    try await persistence.flush(state)
    let saved = try repository.load()
    check("Queued saves persist the latest immutable snapshot", saved == state)
    check("Rapid queued saves coalesce into one write", observations.result.0 == 1)
    check("Session encoding and file writes run off the main thread", !observations.result.1)
    let permission = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
    check("Asynchronous session files retain private permissions", permission == 0o600)
    let previous = state
    state.spaces[0].title = "After flush"
    try await persistence.flush(state)
    let backup = try StateRepository(file: repository.backup).load()
    check("Serial flush preserves the previous valid backup", backup == previous)
    let snapshot = try await persistence.snapshot(state, reason: "before-async-check")
    let snapshotState = try StateRepository(file: snapshot).load()
    check("Asynchronous snapshots reuse the complete session format", snapshotState == state)

    var external = state
    external.sidebarVisible.toggle()
    try StateRepository(file: file).save(external)
    let externalBytes = try Data(contentsOf: file)
    try await persistence.flush(state)
    let externalBackup = try Data(contentsOf: repository.backup)
    try Data("damaged".utf8).write(to: file, options: .atomic)
    try await persistence.flush(state)
    let intactBackup = try Data(contentsOf: repository.backup)
    check("External valid bytes become the backup and a corrupt replacement cannot displace them",
          externalBackup == externalBytes && intactBackup == externalBytes)

    try Data("{\"schemaVersion\":99}".utf8).write(to: file, options: .atomic)
    var rejectedFuture = false
    do { try await persistence.flush(state) } catch StateError.unsupportedVersion { rejectedFuture = true }
    check("Async flush checks external future schema even for an unchanged state", rejectedFuture)
    let futureContents = try String(contentsOf: file, encoding: .utf8)
    check("Failed async flush leaves future schema intact", futureContents == "{\"schemaVersion\":99}")

    let blockedParent = directory.appendingPathComponent("blocked")
    try Data("not a directory".utf8).write(to: blockedParent)
    let retry = SessionPersistence(file: blockedParent.appendingPathComponent("session.json"))
    var failed = false
    do { try await retry.flush(state) } catch { failed = true }
    check("Async write failure is reported to the caller", failed)
    try FileManager.default.removeItem(at: blockedParent)
    try await retry.flush(state)
    let recovered = try StateRepository(file: blockedParent.appendingPathComponent("session.json")).load()
    check("Failed writes can be retried without losing the snapshot", recovered == state)
}

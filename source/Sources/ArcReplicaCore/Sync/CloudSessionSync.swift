import Foundation

/// Local bookmark for optional cloud sync. Absent on older sessions.
/// Passwords stay in the keychain vault and are never part of this snapshot.
public struct CloudSyncBookmark: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var deviceID: UUID
    public var revision: Int
    public var updatedAt: Date
    public init(enabled: Bool, deviceID: UUID = UUID(), revision: Int = 0, updatedAt: Date = Date()) {
        self.enabled = enabled
        self.deviceID = deviceID
        self.revision = revision
        self.updatedAt = updatedAt
    }
}

extension BrowserState {
    /// Call once for a changed local snapshot before saving or publishing it.
    public mutating func advanceCloudRevision(from previous: BrowserState) {
        guard var bookmark = cloudSync, bookmark.enabled || previous.cloudSync?.enabled == true else {
            return
        }
        bookmark.revision += 1
        bookmark.updatedAt = Date()
        cloudSync = bookmark
    }
}

public struct CloudSyncCursor: Codable, Equatable, Sendable {
    public var lastPushedRevision: Int
    public var lastSeenRemoteRevision: Int
    public var lastSeenRemoteDeviceID: UUID?
    public init(
        lastPushedRevision: Int = 0, lastSeenRemoteRevision: Int = 0, lastSeenRemoteDeviceID: UUID? = nil
    ) {
        self.lastPushedRevision = lastPushedRevision
        self.lastSeenRemoteRevision = lastSeenRemoteRevision
        self.lastSeenRemoteDeviceID = lastSeenRemoteDeviceID
    }
}

public struct CloudSyncEnvelope: Codable, Equatable, Sendable {
    public var deviceID: UUID
    public var revision: Int
    public var updatedAt: Date
    public var state: BrowserState
    public init(deviceID: UUID, revision: Int, updatedAt: Date, state: BrowserState) {
        self.deviceID = deviceID
        self.revision = revision
        self.updatedAt = updatedAt
        self.state = state
    }
}

public enum CloudSyncAction: Equatable, Sendable {
    case none
    case push
    case adopt(CloudSyncEnvelope)
    case conflict(CloudSyncEnvelope)
}

public enum CloudSyncError: LocalizedError {
    case disabled
    case unreadable(String)
    public var errorDescription: String? {
        switch self {
        case .disabled: return "云同步未开启。"
        case .unreadable(let text): return text
        }
    }
}

/// Copies the session snapshot into a directory. That directory may be an iCloud Drive folder.
/// A ubiquity container needs a provisioning profile; ad-hoc builds use the chosen folder instead.
public enum CloudSessionSync {
    public static let fileName = "session.sync.json"

    public static func decide(
        local: BrowserState, remote: CloudSyncEnvelope?, cursor: CloudSyncCursor
    ) -> CloudSyncAction {
        guard let sync = local.cloudSync, sync.enabled, sync.revision >= 0 else { return .none }
        guard let remote else { return sync.revision > cursor.lastPushedRevision ? .push : .none }
        if remote.deviceID == sync.deviceID && remote.revision == sync.revision { return .none }
        let localDirty = sync.revision > cursor.lastPushedRevision
        let remoteNew = remote.revision > cursor.lastSeenRemoteRevision && remote.deviceID != sync.deviceID
        if localDirty && remoteNew { return .conflict(remote) }
        if remote.revision > sync.revision && !localDirty { return .adopt(remote) }
        if localDirty && remote.revision <= cursor.lastSeenRemoteRevision { return .push }
        if remote.revision > sync.revision { return .adopt(remote) }
        if localDirty { return .push }
        return .none
    }

    public static func adopt(
        _ remote: CloudSyncEnvelope, keeping deviceID: UUID, enabled: Bool,
        localProfiles: [UUID: BrowserProfile] = [:]
    )
        -> BrowserState
    {
        var next = remote.state
        // An older client can omit workflows entirely. A present collection replaces them, including [:].
        for i in next.profiles.indices {
            let local = localProfiles[next.profiles[i].id]
            next.profiles[i].websiteRuleVersions = local?.websiteRuleVersions
            if next.profiles[i].websiteFillRules == nil { next.profiles[i].websiteFillRules = local?.websiteFillRules }
        }
        next.cloudSync = CloudSyncBookmark(
            enabled: enabled, deviceID: deviceID, revision: remote.revision, updatedAt: remote.updatedAt)
        return next
    }

    public static func push(_ state: BrowserState, to directory: URL) throws {
        guard let sync = state.cloudSync, sync.enabled else { throw CloudSyncError.disabled }
        var snapshot = state
        for i in snapshot.profiles.indices { snapshot.profiles[i].websiteRuleVersions = nil }
        let envelope = CloudSyncEnvelope(
            deviceID: sync.deviceID, revision: sync.revision, updatedAt: sync.updatedAt, state: snapshot)
        let data = try JSONEncoder().encode(envelope)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent(fileName)
        try coordinateWrite(data, to: file)
    }

    public static func pull(from directory: URL) throws -> CloudSyncEnvelope? {
        let file = directory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        let data = try coordinateRead(file)
        do { return try JSONDecoder().decode(CloudSyncEnvelope.self, from: data) } catch {
            throw CloudSyncError.unreadable("云端会话无法读取，已保留本机数据。\(error.localizedDescription)")
        }
    }

    public static func loadCursor(from file: URL) -> CloudSyncCursor {
        guard let data = try? Data(contentsOf: file),
            let cursor = try? JSONDecoder().decode(CloudSyncCursor.self, from: data)
        else { return CloudSyncCursor() }
        return cursor
    }

    public static func saveCursor(_ cursor: CloudSyncCursor, to file: URL) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(cursor).write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }

    /// Returns nil when this signature has no ubiquity container. Call off the main thread.
    public static func ubiquityDirectory() -> URL? {
        guard let container = FileManager.default.url(forUbiquityContainerIdentifier: nil) else { return nil }
        let documents = container.appendingPathComponent("Documents", isDirectory: true)
        try? FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        return documents
    }

    private static func coordinateWrite(_ data: Data, to file: URL) throws {
        var coordinationError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &coordinationError)
        { url in
            do { try data.write(to: url, options: .atomic) } catch { writeError = error }
        }
        if let coordinationError { throw coordinationError }
        if let writeError { throw writeError }
    }

    private static func coordinateRead(_ file: URL) throws -> Data {
        var coordinationError: NSError?
        var readError: Error?
        var data = Data()
        NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: &coordinationError) { url in
            do { data = try Data(contentsOf: url) } catch { readError = error }
        }
        if let coordinationError { throw coordinationError }
        if let readError { throw readError }
        return data
    }
}

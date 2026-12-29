import Foundation

public enum ArcConfigurationReadResult: Sendable {
    case unchanged
    case sourceChangedDuringRead
    case updated(BrowserState)
}

/// Runs source I/O and verification on one background lane, using the existing importer.
/// A changing source is retried by the next poll; it never replaces the current workspace.
public final class ArcConfigurationReader: Sendable {
    public static let shared = ArcConfigurationReader()
    private let queue: DispatchQueue

    public init(queue: DispatchQueue = DispatchQueue(label: "ArcReplica.ConfigurationReader", qos: .utility))
    {
        self.queue = queue
    }

    public func readUpdate(
        from directory: URL, referenceFingerprints: [String: String], force: Bool = false
    ) async throws -> ArcConfigurationReadResult {
        try Task.checkCancellation()
        let result: ArcConfigurationReadResult = try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(
                    with: Result {
                        try autoreleasepool {
                            // Watch known optional documents too, so newly created files are detected.
                            var names = Set(ArcConfigurationImporter.documentNames)
                                .union(referenceFingerprints.keys)
                                .union(["ArcPreferences.json", "User Data/Local State"])
                            if directory.standardizedFileURL
                                == ArcSourceLocator.liveDirectory.standardizedFileURL
                                || ArcSourceLocator.isArchivedSource(directory),
                                !FileManager.default.fileExists(
                                    atPath: directory.appendingPathComponent("ArcPreferences.json").path)
                            {
                                names.insert("ArcPreferences.plist")
                            }
                            let before = try ArcConfigurationImporter.fingerprints(
                                from: directory, names: names)
                            if !force, before == referenceFingerprints { return .unchanged }
                            let imported = try ArcConfigurationImporter.read(from: directory)
                            let verification = try ArcConfigurationVerifier.verify(imported.state)
                            guard verification.failed == 0 else {
                                throw StateError.invalid("Arc 配置一致性核对未通过，已保留现有会话。")
                            }
                            let after = try ArcConfigurationImporter.fingerprints(
                                from: directory, names: names)
                            let importedHashes = imported.state.arcImport?.fingerprints ?? [:]
                            let verifiedHashes = try ArcConfigurationImporter.fingerprints(
                                from: directory, names: Set(importedHashes.keys))
                            guard before == after, importedHashes == verifiedHashes else {
                                return .sourceChangedDuringRead
                            }
                            return .updated(imported.state)
                        }
                    })
            }
        }
        // Cancellation discards a result even if a queued filesystem read already started.
        try Task.checkCancellation()
        return result
    }

    public func readVerifiedState(from directory: URL = ArcConfigurationImporter.defaultDirectory)
        async throws -> BrowserState
    {
        switch try await readUpdate(from: directory, referenceFingerprints: [:], force: true) {
        case .updated(let state): return state
        case .unchanged, .sourceChangedDuringRead:
            throw StateError.invalid("读取期间原 Arc 配置发生变化，已保留当前会话，请稍后重试。")
        }
    }
}

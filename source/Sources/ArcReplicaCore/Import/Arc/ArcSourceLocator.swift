import Foundation

/// Resolves original Arc support data once the real service or application may be gone.
/// Order: explicit override, the live Arc directory, then the private offline archive.
public enum ArcSourceLocator {
    public static let overrideKey = "ARC_REPLICA_ARC_SOURCE"

    public static var liveDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Application Support/Arc")
    }

    /// Private archive of the non-Chromium support documents and caches.
    public static var archiveDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Application Support/ArcReplica/OriginalArcSupport")
    }

    public static func overrideDirectory(environment: [String: String] = ProcessInfo.processInfo.environment)
        -> URL?
    {
        guard let path = environment[overrideKey], !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    public static func readableDirectory(environment: [String: String] = ProcessInfo.processInfo.environment)
        -> URL
    {
        if let override = overrideDirectory(environment: environment) { return override }
        if hasSidebar(liveDirectory) { return liveDirectory }
        if hasSidebar(archiveDirectory) { return archiveDirectory }
        return liveDirectory
    }

    public static func hasSidebar(_ directory: URL) -> Bool {
        FileManager.default.fileExists(atPath: directory.appendingPathComponent("StorableSidebar.json").path)
    }

    public static func isArchivedSource(_ directory: URL) -> Bool {
        directory.standardizedFileURL == archiveDirectory.standardizedFileURL
    }
}

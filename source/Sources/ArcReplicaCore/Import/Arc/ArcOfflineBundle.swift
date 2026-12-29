import CryptoKit
import Foundation

public struct ArcOfflineArchiveReport: Codable, Sendable {
    public var files: Int
    public var bytes: Int64
    public var reused: Int
    public var destination: String
}

public enum ArcOfflineBundleError: LocalizedError {
    case missingSource(String)
    case overlapping(String)
    case liveProfile(String)
    case changedWhileCopying(String)

    public var errorDescription: String? {
        switch self {
        case .missingSource(let text): "来源缺少 \(text)，无法建立离线归档。"
        case .overlapping(let text): text
        case .liveProfile(let text): text
        case .changedWhileCopying(let text): text
        }
    }
}

/// Copies the original Arc support documents and icon caches into the private replica directory
/// so re-import keeps working after the Arc application and its data disappear.
/// `User Data` is owned by `tools/clone_arc_profile.py` and is not duplicated here.
public enum ArcOfflineBundle {
    static let manifestName = "ArchiveManifest.json"
    static let userPreferencesName = "ArcPreferences.plist"
    static let skippedRootNames: Set<String> = ["User Data"]
    static let requiredNames = ["StorableSidebar.json"]

    public static func archive(
        from source: URL = ArcSourceLocator.liveDirectory,
        to destination: URL = ArcSourceLocator.archiveDirectory,
        now: Date = Date()
    ) throws -> ArcOfflineArchiveReport {
        let files = FileManager.default
        let source = source.standardizedFileURL.resolvingSymlinksInPath()
        let destination = destination.standardizedFileURL.resolvingSymlinksInPath()
        guard source != destination else {
            throw ArcOfflineBundleError.overlapping("离线归档目录不能与来源相同。")
        }
        if source.path.hasPrefix(destination.path + "/") || destination.path.hasPrefix(source.path + "/") {
            throw ArcOfflineBundleError.overlapping("离线归档目录不能与来源互相包含。")
        }
        for name in requiredNames where !files.fileExists(atPath: source.appendingPathComponent(name).path) {
            throw ArcOfflineBundleError.missingSource(name)
        }
        let preferences = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Preferences/company.thebrowser.Browser.plist")
        let preferencesData = try? Data(contentsOf: preferences)
        let before = try fingerprint(source: source, preferences: preferencesData)
        try files.createDirectory(
            at: destination, withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        var reused = 0
        var copied = 0
        var bytes: Int64 = 0
        for relative in try relativeFiles(source) {
            if relative == manifestName { continue }
            let from = source.appendingPathComponent(relative)
            let to = destination.appendingPathComponent(relative)
            let data = try Data(contentsOf: from)
            if let existing = try? Data(contentsOf: to), existing == data {
                reused += 1
                continue
            }
            try files.createDirectory(
                at: to.deletingLastPathComponent(), withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            try write(data, to: to)
            copied += 1
            bytes += Int64(data.count)
        }
        if let preferencesData {
            let to = destination.appendingPathComponent(userPreferencesName)
            if (try? Data(contentsOf: to)) == preferencesData {
                reused += 1
            } else {
                try write(preferencesData, to: to)
                copied += 1
                bytes += Int64(preferencesData.count)
            }
        }
        let after = try fingerprint(source: source, preferences: preferencesData)
        guard before == after else {
            throw ArcOfflineBundleError.changedWhileCopying("复制期间原 Arc 数据发生变化，请稍后重试。")
        }
        var manifest =
            (try? JSONDecoder().decode(
                Manifest.self,
                from: Data(contentsOf: destination.appendingPathComponent(manifestName)))) ?? Manifest()
        manifest.updatedAt = now
        manifest.source = source.path
        manifest.fingerprints = after
        manifest.files = try relativeFiles(destination).filter { $0 != manifestName }
        try write(
            try JSONEncoder().encode(manifest),
            to: destination.appendingPathComponent(manifestName))
        return ArcOfflineArchiveReport(
            files: manifest.files.count, bytes: bytes, reused: reused,
            destination: destination.path)
    }

    struct Manifest: Codable {
        var updatedAt: Date?
        var source: String?
        var fingerprints: [String: String] = [:]
        var files: [String] = []
    }

    /// Files worth keeping besides the Chromium profile, relative to the source directory.
    public static func relativeFiles(_ directory: URL) throws -> [String] {
        let root = directory.resolvingSymlinksInPath().standardizedFileURL
        var result: [String] = []
        guard
            let walker = FileManager.default.enumerator(
                at: root, includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey],
                options: [.skipsHiddenFiles])
        else { return result }
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey]
        let base = root.pathComponents
        for case let item as URL in walker {
            let values = try item.resourceValues(forKeys: keys)
            if values.isDirectory == true { continue }
            guard values.isRegularFile == true else { continue }
            // `/var` and `/private/var` can mix between the caller and the enumerator.
            let parts = item.resolvingSymlinksInPath().standardizedFileURL.pathComponents
            guard parts.count > base.count, Array(parts.prefix(base.count)) == base else { continue }
            let relative = parts.dropFirst(base.count).joined(separator: "/")
            let top = relative.split(separator: "/").first.map(String.init) ?? ""
            if skippedRootNames.contains(top) { continue }
            result.append(relative)
        }
        return result.sorted()
    }

    /// Hashes the configuration documents and caches so a moving source is detected.
    public static func fingerprint(source: URL, preferences: Data?) throws -> [String: String] {
        var result: [String: String] = [:]
        for relative in try relativeFiles(source) where relative.hasPrefix("Storable") {
            let data = try Data(contentsOf: source.appendingPathComponent(relative))
            result[relative] = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        if let preferences {
            result[userPreferencesName] = SHA256.hash(data: preferences).map { String(format: "%02x", $0) }
                .joined()
        }
        return result
    }

    static func write(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}

extension ArcSourceLocator {
    public static func isLive(_ directory: URL) -> Bool {
        directory.standardizedFileURL == liveDirectory.standardizedFileURL
    }
}

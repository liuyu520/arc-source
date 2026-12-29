import CryptoKit
import Foundation

public struct ArcChromiumSnapshotReport: Codable, Sendable {
    public var files: Int
    public var bytes: Int64
    public var source: String
    public var destination: String
}

/// Refreshes the private Chromium copy of the data the application actually reads
/// (history, cookies, logins, favicons, extensions, preferences).
/// The original profile must not be running, otherwise a copied database could miss its WAL.
/// `tools/clone_arc_profile.py` still provides the full-fidelity copy; this covers refresh-in-place.
public enum ArcChromiumSnapshot {
    public enum SnapshotError: LocalizedError {
        case running
        case missing(String)
        case changed(String)
        public var errorDescription: String? {
            switch self {
            case .running: "原 Arc 正在运行。退出 Arc 后再刷新离线副本。"
            case .missing(let text): "原 Arc 数据缺少 \(text)。"
            case .changed(let text): "复制期间 \(text) 发生变化，已保留旧副本。"
            }
        }
    }

    public static var liveDirectory: URL {
        ArcSourceLocator.liveDirectory.appendingPathComponent("User Data")
    }

    public static var destinationDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Application Support/ArcReplica/Chromium/User Data")
    }

    /// Profile-relative files worth keeping for the import pipeline.
    static let names = [
        "History", "Cookies", "Login Data", "Web Data", "Favicons", "Preferences",
        "Secure Preferences", "Extensions", "Local Extension Settings", "Local Storage",
    ]

    public static func arcIsRunning() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = ["-x", "Arc"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    public static func profileNames(in directory: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? [])
            .filter { $0 == "Default" || $0.hasPrefix("Profile ") }.sorted()
    }

    public static func refresh(
        from source: URL = liveDirectory, to destination: URL = destinationDirectory,
        checkRunning: Bool = true
    ) throws -> ArcChromiumSnapshotReport {
        let files = FileManager.default
        let source = source.resolvingSymlinksInPath()
        let destination = destination.resolvingSymlinksInPath()
        guard source != destination else { throw SnapshotError.changed("来源与目标相同") }
        for name in ["Local State", "Default/Preferences"]
        where
            !files.fileExists(atPath: source.appendingPathComponent(name).path)
        {
            throw SnapshotError.missing(name)
        }
        if checkRunning, arcIsRunning() { throw SnapshotError.running }
        let profiles = profileNames(in: source)
        guard !profiles.isEmpty else { throw SnapshotError.missing("个人资料目录") }
        let before = try fingerprint(source, profiles: profiles)
        var copied = 0
        var bytes: Int64 = 0
        for relative in try relativeFiles(source, profiles: profiles) {
            let from = source.appendingPathComponent(relative)
            let to = destination.appendingPathComponent(relative)
            let data = try Data(contentsOf: from)
            if (try? Data(contentsOf: to)) == data { continue }
            try files.createDirectory(
                at: to.deletingLastPathComponent(), withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            let staging = to.deletingLastPathComponent()
                .appendingPathComponent(".arc-snapshot-" + UUID().uuidString)
            try data.write(to: staging, options: .atomic)
            try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: staging.path)
            _ = try files.replaceItemAt(to, withItemAt: staging)
            copied += 1
            bytes += Int64(data.count)
        }
        let after = try fingerprint(source, profiles: profiles)
        guard before == after else {
            throw SnapshotError.changed("原 Arc 数据")
        }
        return ArcChromiumSnapshotReport(
            files: copied, bytes: bytes, source: source.path,
            destination: destination.path)
    }

    /// Same shape as `tools/clone_arc_profile.py`: known profile databases and preference files.
    public static func relativeFiles(_ directory: URL, profiles: [String]) throws -> [String] {
        var result = ["Local State"]
        let files = FileManager.default
        for profile in profiles {
            let root = directory.appendingPathComponent(profile)
            for name in names {
                let url = root.appendingPathComponent(name)
                var isDirectory: ObjCBool = false
                guard files.fileExists(atPath: url.path, isDirectory: &isDirectory) else { continue }
                if !isDirectory.boolValue {
                    result.append(profile + "/" + name)
                    continue
                }
                let root = url.resolvingSymlinksInPath().standardizedFileURL
                guard
                    let walker = files.enumerator(
                        at: root, includingPropertiesForKeys: [.isRegularFileKey],
                        options: [.skipsHiddenFiles])
                else { continue }
                let base = root.pathComponents
                for case let item as URL in walker {
                    guard (try? item.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true
                    else { continue }
                    let parts = item.resolvingSymlinksInPath().standardizedFileURL.pathComponents
                    guard parts.count > base.count, Array(parts.prefix(base.count)) == base else { continue }
                    let tail = parts.dropFirst(base.count).joined(separator: "/")
                    result.append(profile + "/" + name + "/" + tail)
                }
            }
        }
        return result.sorted()
    }

    static func fingerprint(_ directory: URL, profiles: [String]) throws -> [String: String] {
        var result: [String: String] = [:]
        for relative in try relativeFiles(directory, profiles: profiles) {
            let data = try Data(contentsOf: directory.appendingPathComponent(relative))
            result[relative] = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        return result
    }
}

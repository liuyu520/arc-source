import ArcCrashLog
import Darwin
import Foundation

/// Writes a text report when the process is killed by a fatal signal or an uncaught exception.
/// Normal launches use `~/Library/Logs/Arc Replica/Crashes`. A session selected with
/// `ARC_REPLICA_STATE` keeps its reports beside that session so checks do not mix with daily use.
public enum CrashLog {
    private static var installed = false

    public static func install(directory: URL? = nil) {
        if installed { return }
        let preferred = directory ?? defaultDirectory()
        let ready = install(at: preferred) || install(at: fallbackDirectory())
        installed = true
        if ready {
            note("process-start")
        } else {
            fputs("Arc Replica could not open a crash log.\n", stderr)
        }
    }

    /// One short event. Newlines are flattened. Paths, queries and typed text do not belong here.
    public static func note(_ message: String) {
        let flat = message.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let limited = String(flat.prefix(160))
        guard !limited.isEmpty else { return }
        limited.withCString { arc_crash_log_breadcrumb($0) }
    }

    /// Origin only: scheme, host and port. Path and query can carry private page data.
    public static func openSummary(_ url: URL) -> String {
        var origin = (url.scheme ?? "-") + "://"
        if let host = url.host {
            origin += host
            if let port = url.port { origin += ":\(port)" }
        } else {
            origin += "-"
        }
        return "open " + origin
    }

    public static func noteOpen(_ url: URL) { note(openSummary(url)) }

    public static func markCleanExit() { arc_crash_log_mark_clean() }

    private final class CatchWork {
        let body: () -> Void
        init(_ body: @escaping () -> Void) { self.body = body }
    }

    /// Nil when `body` returns. Otherwise `name: reason`.
    /// WebKit raises `NSException` for a suspended view. `try` does not catch it, and the
    /// process aborts. Call sites that must keep running report the text instead.
    public static func catching(_ body: @escaping () -> Void) -> String? {
        let work = CatchWork(body)
        let handle = Unmanaged.passRetained(work)
        defer { handle.release() }
        var buffer = [CChar](repeating: 0, count: 240)
        let failed = buffer.withUnsafeMutableBufferPointer { raw -> Int32 in
            guard let base = raw.baseAddress else { return 1 }
            return arc_objc_catch({ context in
                guard let context else { return }
                Unmanaged<CatchWork>.fromOpaque(context).takeUnretainedValue().body()
            }, handle.toOpaque(), base, raw.count)
        }
        if failed == 0 { return nil }
        return String(cString: buffer)
    }

    private static func defaultDirectory() -> URL {
        if let state = ProcessInfo.processInfo.environment["ARC_REPLICA_STATE"], !state.isEmpty {
            return URL(fileURLWithPath: state, isDirectory: false)
                .deletingLastPathComponent()
                .appendingPathComponent("Crashes", isDirectory: true)
        }
        return FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs/Arc Replica/Crashes", isDirectory: true)
    }

    private static func fallbackDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("ArcReplicaCrashes", isDirectory: true)
    }

    private static func install(at directory: URL) -> Bool {
        let manager = FileManager.default
        do {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            fputs("Crash log directory is unavailable: \(directory.path)\n", stderr)
            return false
        }
        try? manager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
        archiveUncleanSessions(in: directory)
        trimOldReports(in: directory)
        let executable = Bundle.main.executableURL?.path ?? CommandLine.arguments.first ?? "unknown"
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        let version = "\(short) (\(build))"
        let system = ProcessInfo.processInfo.operatingSystemVersionString
        let code = directory.path.withCString { directoryPath in
            executable.withCString { process in
                version.withCString { versionText in
                    system.withCString { systemText in
                        arc_crash_log_install(directoryPath, process, versionText, systemText)
                    }
                }
            }
        }
        return code == 0
    }

    /// A session file without a clean marker means the previous process never returned from `run`
    /// or was killed before the signal handler could run (`SIGKILL`). Leave a copy beside it.
    private static func archiveUncleanSessions(in directory: URL) {
        let manager = FileManager.default
        guard let names = try? manager.contentsOfDirectory(atPath: directory.path) else { return }
        for name in names where name.hasPrefix("session-") && name.hasSuffix(".log") {
            let pidText = name.dropFirst("session-".count).dropLast(".log".count)
            guard let pid = Int32(pidText), pid > 0 else { continue }
            if otherProcessIsRunning(pid) { continue }
            let source = directory.appendingPathComponent(name)
            guard let text = try? String(contentsOf: source, encoding: .utf8) else { continue }
            let clean = text.split(separator: "\n", omittingEmptySubsequences: false).contains {
                $0 == "clean" || $0.hasPrefix("clean ")
            }
            if clean {
                try? manager.removeItem(at: source)
                continue
            }
            let modified = (try? manager.attributesOfItem(atPath: source.path)[.modificationDate] as? Date) ?? Date()
            var destination = directory.appendingPathComponent("unclean-\(pid)-\(Int(modified.timeIntervalSince1970)).log")
            var duplicate = 1
            while manager.fileExists(atPath: destination.path) {
                destination = directory.appendingPathComponent(
                    "unclean-\(pid)-\(Int(modified.timeIntervalSince1970))-\(duplicate).log")
                duplicate += 1
            }
            do {
                try manager.copyItem(at: source, to: destination)
                try manager.removeItem(at: source)
            } catch {
                fputs("Could not archive an interrupted session: \(source.path)\n", stderr)
            }
        }
    }

    private static func otherProcessIsRunning(_ pid: Int32) -> Bool {
        if pid <= 0 || pid == getpid() { return false }
        if kill(pid, 0) == 0 { return true }
        return errno == EPERM
    }

    private static func trimOldReports(in directory: URL) {
        let manager = FileManager.default
        guard
            let urls = try? manager.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles])
        else { return }
        let reports = urls.filter {
            let name = $0.lastPathComponent
            return name.hasPrefix("crash-") || name.hasPrefix("unclean-")
        }
        let ordered = reports.sorted { lhs, rhs in
            let left = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
                ?? .distantPast
            let right = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate)
                ?? .distantPast
            return left > right
        }
        for url in ordered.dropFirst(30) {
            try? manager.removeItem(at: url)
        }
    }
}

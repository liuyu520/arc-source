import ArcReplicaCore
import Darwin
import Foundation

func consumeCrashProbe() {
    let arguments = CommandLine.arguments
    guard arguments.count >= 4, arguments[1] == "--crash-probe" else { return }
    CrashLog.install(directory: URL(fileURLWithPath: arguments[2], isDirectory: true))
    CrashLog.note("probe-ready")
    switch arguments[3] {
    case "abort":
        abort()
    case "exception":
        NSException(
            name: NSExceptionName(rawValue: "ArcReplicaProbe"),
            reason: "synthetic uncaught exception",
            userInfo: nil
        ).raise()
        abort()
    case "fatal":
        fatalError("synthetic fatal")
    case "unclean":
        _exit(0)
    case "relaunch":
        CrashLog.markCleanExit()
        exit(0)
    default:
        fputs("unknown crash probe\n", stderr)
        exit(2)
    }
}

func runCrashLogChecks() throws {
    let secret = URL(string: "https://example.com:8443/private/path?token=secret")!
    check(
        "Open breadcrumb keeps only the origin",
        CrashLog.openSummary(secret) == "open https://example.com:8443"
            && !CrashLog.openSummary(secret).contains("token")
            && !CrashLog.openSummary(secret).contains("private"))
    check(
        "Open breadcrumb survives a missing host",
        CrashLog.openSummary(URL(string: "file:///tmp/document.html")!) == "open file://-")

    let root = FileManager.default.temporaryDirectory.appendingPathComponent(
        "arc-crash-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let executable = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
    guard FileManager.default.isExecutableFile(atPath: executable.path) else {
        throw StateError.invalid("Crash probe executable is missing: \(executable.path)")
    }

    func names(in directory: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
    }
    func text(in directory: URL) throws -> String {
        try names(in: directory).map { name in
            let file = directory.appendingPathComponent(name)
            let body = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
            return "FILE \(name)\n\(body)"
        }.joined(separator: "\n")
    }
    func expect(_ name: String, _ condition: Bool, _ details: String) {
        if !condition { fputs("FAIL \(name)\n\(details)\n", stderr) }
        check(name, condition)
    }
    func spawn(_ mode: String, in directory: URL) throws -> (Process, String) {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let stderrURL = directory.appendingPathComponent("stderr.txt")
        FileManager.default.createFile(atPath: stderrURL.path, contents: Data())
        let stderr = try FileHandle(forWritingTo: stderrURL)
        let process = Process()
        process.executableURL = executable
        process.arguments = ["--crash-probe", directory.path, mode]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = stderr
        process.standardInput = FileHandle.nullDevice
        try process.run()
        let deadline = Date().addingTimeInterval(20)
        while process.isRunning, Date() < deadline {
            Thread.sleep(forTimeInterval: 0.02)
        }
        if process.isRunning { process.terminate() }
        try? stderr.close()
        let errText = (try? String(contentsOf: stderrURL, encoding: .utf8)) ?? ""
        return (process, errText)
    }
    func mode(_ value: Int32) -> Int { Int(value) & 0o777 }

    let cleanDirectory = root.appendingPathComponent("clean", isDirectory: true)
    try FileManager.default.createDirectory(at: cleanDirectory, withIntermediateDirectories: true)
    let planted = cleanDirectory.appendingPathComponent("session-999999.log")
    try "arc-replica-session 1\npid 999999\nbreadcrumb already-finished\nclean 2000-01-01T00:00:00Z\n".write(
        to: planted, atomically: true, encoding: .utf8)
    let relaunchedClean = try spawn("relaunch", in: cleanDirectory)
    let cleanNames = try names(in: cleanDirectory)
    expect(
        "A finished session is not archived as a crash",
        relaunchedClean.0.terminationReason == .exit && relaunchedClean.0.terminationStatus == 0
            && !cleanNames.contains { $0.hasPrefix("unclean-") || $0.hasPrefix("session-") },
        try text(in: cleanDirectory))

    let interrupted = root.appendingPathComponent("interrupted", isDirectory: true)
    let killed = try spawn("unclean", in: interrupted)
    let interruptedNames = try names(in: interrupted)
    let interruptedText = try text(in: interrupted)
    expect(
        "A killed process leaves its session breadcrumb",
        killed.0.terminationReason == .exit && killed.0.terminationStatus == 0
            && interruptedNames.contains { $0.hasPrefix("session-") }
            && interruptedText.contains("probe-ready")
            && !interruptedNames.contains { $0.hasPrefix("crash-") },
        interruptedText)
    if let session = interruptedNames.first(where: { $0.hasPrefix("session-") }) {
        let permissions = try FileManager.default.attributesOfItem(
            atPath: interrupted.appendingPathComponent(session).path)[.posixPermissions] as? Int
        expect("Session log stays private", mode(Int32(permissions ?? 0)) == 0o600, interruptedText)
    } else {
        check("Session log stays private", false)
    }
    let resumed = try spawn("relaunch", in: interrupted)
    let resumedNames = try names(in: interrupted)
    let resumedText = try text(in: interrupted)
    expect(
        "The next launch archives the interrupted session",
        resumed.0.terminationStatus == 0
            && resumedNames.contains { $0.hasPrefix("unclean-") }
            && !resumedNames.contains { $0.hasPrefix("session-") }
            && resumedText.contains("probe-ready"),
        resumedText)

    let signals: [(String, Int32)] = [("abort", SIGABRT), ("exception", SIGABRT), ("fatal", 0)]
    for (probe, signal) in signals {
        let directory = root.appendingPathComponent(probe, isDirectory: true)
        let result = try spawn(probe, in: directory)
        let listing = try names(in: directory)
        let body = try text(in: directory) + "\nSTDERR\n" + result.1
        let crashed = result.0.terminationReason == .uncaughtSignal
        let signalMatches = signal == 0
            ? [SIGABRT, SIGTRAP, SIGILL].contains(result.0.terminationStatus)
            : result.0.terminationStatus == signal
        expect(
            "\(probe) probe dies by the fatal signal",
            crashed && signalMatches,
            "reason \(result.0.terminationReason.rawValue) status \(result.0.terminationStatus)\n\(body)")
        expect(
            "\(probe) probe writes the breadcrumb and stack",
            listing.contains { $0.hasPrefix("crash-") }
                && body.contains("probe-ready")
                && body.contains("--- addresses ---")
                && body.contains("0x")
                && body.contains("--- symbols ---"),
            body)
        if probe == "abort" {
            expect("Abort log names SIGABRT", body.contains("signal SIGABRT"), body)
        }
        if probe == "exception" {
            expect(
                "Exception log keeps the name and reason",
                body.contains("ArcReplicaProbe") && body.contains("synthetic uncaught exception"),
                body)
        }
        if probe == "fatal" {
            expect("Fatal stderr keeps the Swift message", result.1.contains("synthetic fatal"), body)
        }
        if let crash = listing.first(where: { $0.hasPrefix("crash-") }) {
            let permissions = try FileManager.default.attributesOfItem(
                atPath: directory.appendingPathComponent(crash).path)[.posixPermissions] as? Int
            expect("\(probe) crash log stays private", mode(Int32(permissions ?? 0)) == 0o600, body)
            let directoryMode = try FileManager.default.attributesOfItem(atPath: directory.path)[.posixPermissions]
                as? Int
            expect("\(probe) crash directory stays private", mode(Int32(directoryMode ?? 0)) == 0o700, body)
        } else {
            check("\(probe) crash log stays private", false)
            check("\(probe) crash directory stays private", false)
        }
    }
}

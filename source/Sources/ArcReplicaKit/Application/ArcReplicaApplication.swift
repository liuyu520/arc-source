import AppKit
import ArcNativeBridge
import ArcReplicaCore

@MainActor public enum ArcReplicaApplication {
    static func argument(_ name: String) -> String? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: name), args.indices.contains(index + 1) else { return nil }
        return args[index + 1]
    }

    static var checkingHeadlessRuntime: Bool {
        argument("--runtime-test") != nil && (CommandLine.arguments.contains("--page-activity-only")
            || CommandLine.arguments.contains("--little-arc-only")
            || CommandLine.arguments.contains("--tools-only")
            || CommandLine.arguments.contains("--web-context-menu-only")
            || CommandLine.arguments.contains("--page-find-only")
            || CommandLine.arguments.contains("--website-automation-only")
            || CommandLine.arguments.contains("--space-bar-only")
            || CommandLine.arguments.contains("--space-cookies-only"))
    }

    public static func run() {
        // Armed before AppKit or the native loop. A normal return is a clean exit; a fatal signal
        // skips this defer and leaves the session file for the next launch.
        CrashLog.install()
        defer { CrashLog.markCleanExit() }
        let args = CommandLine.arguments
        if checkingHeadlessRuntime {
            let environment = ProcessInfo.processInfo.environment
            guard environment["ARC_REPLICA_DISABLE_NETWORK"] == "1",
                let state = environment["ARC_REPLICA_STATE"],
                URL(fileURLWithPath: state).resolvingSymlinksInPath().path.hasPrefix(
                    FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path + "/")
            else {
                fputs("Headless checks require temporary state and disabled external navigation.\n", stderr)
                return
            }
        }
        var native: NativeBrowserEngine?
        if args.contains("--native-ui-test") {
            guard let root = argument("--native-root"),
                let fixture = argument("--fixture").flatMap(URL.init(string:)),
                let state = ProcessInfo.processInfo.environment["ARC_REPLICA_STATE"],
                URL(fileURLWithPath: root).resolvingSymlinksInPath().path.hasPrefix(
                    FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path + "/"),
                URL(fileURLWithPath: state).resolvingSymlinksInPath().path.hasPrefix(
                    FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path + "/"),
                fixture.host == "127.0.0.1", fixture.scheme == "http"
            else {
                fputs(
                    "Native UI verification requires temporary state/profile roots and a loopback fixture.\n",
                    stderr)
                return
            }
            native = NativeBrowserEngine(profileRoot: URL(fileURLWithPath: root), fixtureOrigin: fixture)
        }
        let app: NSApplication
        if native != nil {
            guard let compatible = ARCreateBrowserApplication() else {
                fputs("Native application class is unavailable.\n", stderr)
                return
            }
            app = compatible
        } else {
            app = NSApplication.shared
        }
        let delegate = AppDelegate(engine: native)
        app.delegate = delegate
        app.setActivationPolicy(checkingHeadlessRuntime ? .accessory : .regular)
        if let native {
            do {
                guard let framework = NativeBrowserEngine.defaultFrameworkPath() else {
                    fputs(
                        "ArcCore.framework is missing: neither this bundle nor the original Arc.app has it.\n",
                        stderr)
                    return
                }
                (app as? ARBrowserApplication)?.nativeTerminationHandler = { [weak delegate] in
                    delegate?.beginNativeTermination()
                }
                try native.initialize(frameworkPath: framework)
                let code = withExtendedLifetime(delegate) { native.runtime!.run() }
                if let path = argument("--native-ui-test"),
                    let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
                    var report = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
                {
                    var checks = report["checks"] as? [[String: Any]] ?? []
                    checks.append([
                        "name": "Native host returns through the engine shutdown contract",
                        "passed": code == 0 && native.terminationAccepted,
                    ])
                    report["checks"] = checks
                    report["failed"] = checks.filter { $0["passed"] as? Bool != true }.count
                    report["passed"] = checks.filter { $0["passed"] as? Bool == true }.count
                    report["native_run_loop_returned"] = true
                    report["native_run_loop_exit_code"] = code
                    if let result = try? JSONSerialization.data(
                        withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
                    {
                        try? result.write(to: URL(fileURLWithPath: path))
                    }
                }
            } catch {
                fputs(
                    "Native UI initialization failed: \((error as NSError).domain) / \((error as NSError).code)\n",
                    stderr)
            }
        } else {
            withExtendedLifetime(delegate) { app.run() }
        }
    }
}

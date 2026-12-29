import AppKit
import Carbon

let applicationURL = URL(fileURLWithPath: "/Applications/Arc Link Router.app")
let stateDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Arc Link Router", isDirectory: true)
let backupURL = stateDirectory.appendingPathComponent("previous-handlers.json")
let receiptURL = stateDirectory.appendingPathComponent("last-result.json")

func save(_ object: [String: String], to url: URL) throws {
    try FileManager.default.createDirectory(at: stateDirectory, withIntermediateDirectories: true,
                                          attributes: [.posixPermissions: 0o700])
    try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]).write(to: url, options: .atomic)
}

func handlers() -> [String: String] {
    var result: [String: String] = [:]
    for scheme in ["http", "https"] {
        result[scheme] = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "\(scheme)://example.com/")!)?.path ?? ""
    }
    return result
}

func changeHandlers(_ targets: [(String, URL)], index: Int = 0) {
    guard index < targets.count else {
        print(handlers())
        exit(0)
    }
    let (scheme, target) = targets[index]
    NSWorkspace.shared.setDefaultApplication(at: target, toOpenURLsWithScheme: scheme) { error in
        DispatchQueue.main.async {
            if let error = error {
                fputs("Default handler change failed: \(error.localizedDescription)\n", stderr)
                exit(1)
            }
            changeHandlers(targets, index: index + 1)
        }
    }
}

final class Router: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            DispatchQueue.main.async { self.route(url) }
        }
    }

    private func route(_ url: URL) {
        do {
            guard ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
                  url.host != nil, url.user == nil, url.password == nil else {
                throw NSError(domain: "ArcLinkRouter", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "Only HTTP/HTTPS links without embedded credentials are supported."])
            }
            guard let scriptURL = Bundle.main.url(forResource: "arc_open_url", withExtension: "applescript") else {
                throw NSError(domain: "ArcLinkRouter", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: "The Arc routing script could not be loaded."])
            }
            var target = url.absoluteString
            if url.path.isEmpty, let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
                var normalized = components
                normalized.path = "/"
                target = normalized.string ?? target
            }
            let arcTarget = NSAppleEventDescriptor(bundleIdentifier: "company.thebrowser.Browser")
            let permission = AEDeterminePermissionToAutomateTarget(arcTarget.aeDesc,
                                                                   AEEventClass(typeWildCard),
                                                                   AEEventID(typeWildCard), true)
            guard permission == noErr else {
                // A disabled AMFI configuration can make TCC refuse to prompt at
                // all. Do not present that as a missing Automation checkbox.
                let check = Process()
                let output = Pipe()
                check.executableURL = URL(fileURLWithPath: "/usr/sbin/sysctl")
                check.arguments = ["-n", "kern.bootargs"]
                check.standardOutput = output
                check.standardError = FileHandle.nullDevice
                try check.run()
                let data = output.fileHandleForReading.readDataToEndOfFile()
                check.waitUntilExit()
                let bootArguments = String(data: data, encoding: .utf8) ?? ""
                if bootArguments.split(whereSeparator: { $0.isWhitespace }).contains("amfi_get_out_of_my_way=0x1") {
                    throw NSError(domain: "ArcLinkRouter.SystemPolicy", code: Int(permission),
                                  userInfo: [NSLocalizedDescriptionKey: "当前系统以 amfi_get_out_of_my_way=0x1 启动。此配置可能导致 macOS 拒绝自动化授权且不显示允许开关。\n请先确认并恢复 AMFI、重新启动，再重试授权。中转应用不会自行修改启动参数或系统权限数据库。"])
                }
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(permission),
                              userInfo: [NSLocalizedDescriptionKey: "macOS 未授予控制 Arc 的自动化权限（\(permission)）。请在系统设置的自动化列表中允许 Arc Link Router 控制 Arc。"])
            }
            // Invoke the shared handler directly; no shell or URL interpolation
            // outside an escaped AppleScript string literal is involved.
            let literal = target.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
                .replacingOccurrences(of: "\r", with: "%0D")
                .replacingOccurrences(of: "\n", with: "%0A")
            let source = try String(contentsOf: scriptURL, encoding: .utf8)
                .replacingOccurrences(of: "on run arguments", with: "on routeURL(arguments)")
                .replacingOccurrences(of: "end run", with: "end routeURL")
                + "\nrouteURL({\"\(literal)\", \"window\"})\n"
            guard let script = NSAppleScript(source: source) else {
                throw NSError(domain: "ArcLinkRouter", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: "The Arc routing script could not be compiled."])
            }
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            if let error = error {
                throw NSError(domain: "ArcLinkRouter", code: 3,
                              userInfo: [NSLocalizedDescriptionKey: error[NSAppleScript.errorMessage] as? String ?? "Arc automation failed."])
            }
            guard let outcome = result.stringValue, ["opened", "reused"].contains(outcome) else {
                throw NSError(domain: "ArcLinkRouter", code: 4,
                              userInfo: [NSLocalizedDescriptionKey: "Arc returned no routing result; no automatic retry was attempted."])
            }
            try save(["result": outcome, "event": UUID().uuidString,
                      "time": ISO8601DateFormatter().string(from: Date())], to: receiptURL)
        } catch {
            let safeMessage = error.localizedDescription.replacingOccurrences(of: url.absoluteString, with: "<URL>")
            try? save(["result": "failed", "event": UUID().uuidString, "error": safeMessage], to: receiptURL)
            let alert = NSAlert()
            alert.messageText = "Arc 链接打开失败"
            alert.informativeText = error.localizedDescription + "\n未重试新建标签，也未改变默认浏览器。"
            alert.runModal()
        }
    }
}

if CommandLine.arguments.contains("--status") {
    print(handlers())
    exit(0)
}
if CommandLine.arguments.contains("--set-default") {
    do {
        if !FileManager.default.fileExists(atPath: backupURL.path) {
            try save(handlers(), to: backupURL)
        }
    } catch {
        fputs("Cannot save previous handlers: \(error)\n", stderr)
        exit(1)
    }
    changeHandlers([("http", applicationURL), ("https", applicationURL)])
    RunLoop.main.run()
} else if CommandLine.arguments.contains("--restore-default") {
    do {
        let previous = try JSONSerialization.jsonObject(with: Data(contentsOf: backupURL)) as! [String: String]
        let targets = try ["http", "https"].map { scheme -> (String, URL) in
            guard let path = previous[scheme], !path.isEmpty, FileManager.default.fileExists(atPath: path) else {
                throw NSError(domain: "ArcLinkRouter", code: 5, userInfo: [NSLocalizedDescriptionKey: "Previous browser is unavailable."])
            }
            return (scheme, URL(fileURLWithPath: path))
        }
        changeHandlers(targets)
        RunLoop.main.run()
    } catch {
        fputs("Cannot restore previous handlers: \(error)\n", stderr)
        exit(1)
    }
} else {
    let application = NSApplication.shared
    let delegate = Router()
    application.delegate = delegate
    application.setActivationPolicy(.accessory)
    application.run()
}

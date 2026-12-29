import AppKit
import ApplicationServices
import Carbon

// Diagnostic receipts never contain AXValue, titles, URLs or page text.
// Remember the user's handling choice; background launches never prompt for permissions.
let stateDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Arc Command Bar Helper", isDirectory: true)
let receiptURL = stateDirectory.appendingPathComponent("diagnostic.json")

func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
}

func elementAttribute(_ element: AXUIElement, _ name: String) -> AXUIElement? {
    guard let value = attribute(element, name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AXUIElement)
}

func structuralDescription(_ element: AXUIElement) -> [String: Any] {
    var result: [String: Any] = [:]
    for name in [kAXRoleAttribute, kAXSubroleAttribute] {
        if let value = attribute(element, name) as? String { result[name] = value }
    }
    // Only emit a boolean for the exact known command-bar placeholder. Do not
    // save arbitrary placeholder strings or other potentially personal labels.
    let placeholder = attribute(element, "AXPlaceholderValue") as? String
    result["knownCommandBarPlaceholder"] = ["Search or Enter URL...", "Search or Enter URL…"]
        .contains(placeholder ?? "")
    if let children = attribute(element, kAXChildrenAttribute) as? [AXUIElement] {
        result["childRoles"] = children.prefix(30).map {
            attribute($0, kAXRoleAttribute) as? String ?? "unknown"
        }
    }
    return result
}

final class Helper: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var previous: Data?
    private var eventTap: CFMachPort?
    private var eventSource: CFRunLoopSource?
    private var pending = false
    private var swallowedReturn = false
    private let syntheticMarker: Int64 = 0x415243434248
    private var enabledItem: NSMenuItem?
    private var controlWindow: NSWindow?
    private var statusLabel: NSTextField?
    private var handlingButton: NSButton?
    private var lastOutcome = "尚未启用；请先授权辅助功能，再点击启用。"

    @objc private func showControls() {
        if controlWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 570, height: 300),
                                  styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = "Arc 搜索框回车去重"
            window.isReleasedWhenClosed = false
            let explanation = NSTextField(wrappingLabelWithString: "仅在原版 Arc 搜索框输入完整 HTTP(S) 网址并按普通回车时查找已有标签。\n不会改变默认浏览器；关闭此窗口不会退出程序。尚待真实搜索框验收。")
            explanation.frame = NSRect(x: 24, y: 207, width: 522, height: 68)
            let label = NSTextField(wrappingLabelWithString: "")
            label.frame = NSRect(x: 24, y: 118, width: 522, height: 80)
            statusLabel = label
            let permission = NSButton(title: "打开辅助功能设置", target: self, action: #selector(openAccessibilitySettings))
            permission.frame = NSRect(x: 24, y: 66, width: 180, height: 34)
            let handling = NSButton(title: "启用回车去重", target: self, action: #selector(toggleHandling))
            handling.frame = NSRect(x: 220, y: 66, width: 180, height: 34)
            handlingButton = handling
            let quit = NSButton(title: "退出程序", target: self, action: #selector(quit))
            quit.frame = NSRect(x: 416, y: 66, width: 130, height: 34)
            for view in [explanation, label, permission, handling, quit] { window.contentView?.addSubview(view) }
            window.center()
            controlWindow = window
        }
        refreshControls()
        controlWindow?.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    private func refreshControls() {
        let trusted = AXIsProcessTrusted() ? "已授权" : "未授权（更新程序后可能需重新允许）"
        let active = eventTap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false
        statusLabel?.stringValue = "辅助功能：\(trusted)\n回车处理：\(active ? "已启用" : "未启用")\n最近状态：\(lastOutcome)"
        handlingButton?.title = preferences.bool(forKey: "handlingEnabled") ? "停用回车去重" : "启用回车去重"
    }

    @objc private func openAccessibilitySettings() {
        requestPermission()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showControls()
        return true
    }

    private func commandField() -> AXUIElement? {
        guard let front = NSWorkspace.shared.frontmostApplication,
              front.bundleIdentifier == "company.thebrowser.Browser" else { return nil }
        let application = AXUIElementCreateApplication(front.processIdentifier)
        guard let field = elementAttribute(application, kAXFocusedUIElementAttribute),
              attribute(field, kAXRoleAttribute) as? String == kAXTextFieldRole,
              let placeholder = attribute(field, "AXPlaceholderValue") as? String,
              ["Search or Enter URL...", "Search or Enter URL…"].contains(placeholder),
              let parent = elementAttribute(field, kAXParentAttribute),
              attribute(parent, kAXRoleAttribute) as? String == kAXWindowRole else { return nil }
        return field
    }

    private func targetURL(_ field: AXUIElement) -> String? {
        guard let raw = attribute(field, kAXValueAttribute) as? String else { return nil }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.unicodeScalars.contains(where: { CharacterSet.whitespacesAndNewlines.union(.controlCharacters).contains($0) }),
              var parts = URLComponents(string: value),
              ["http", "https"].contains(parts.scheme?.lowercased() ?? ""),
              let host = parts.host, !host.isEmpty, parts.user == nil, parts.password == nil else { return nil }
        if parts.path.isEmpty { parts.path = "/" }
        return parts.string
    }

    private func result(_ outcome: String) {
        lastOutcome = outcome
        refreshControls()
        let object = ["event": UUID().uuidString, "result": outcome,
                      "time": ISO8601DateFormatter().string(from: Date())]
        do {
            try FileManager.default.createDirectory(at: stateDirectory, withIntermediateDirectories: true,
                                                   attributes: [.posixPermissions: 0o700])
            let url = stateDirectory.appendingPathComponent("last-result.json")
            let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            try data.write(to: url, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        } catch {
            lastOutcome = "无法保存状态；未记录任何输入内容。"
            refreshControls()
        }
    }

    private let preferences = UserDefaults.standard
    private var nextRecovery = Date.distantPast

    @objc private func toggleHandling() {
        let requested = !preferences.bool(forKey: "handlingEnabled")
        preferences.set(requested, forKey: "handlingEnabled")
        if !requested {
            disableHandling()
        } else {
            enableHandling(prompt: true)
        }
        capture()
    }

    private func disableHandling() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = eventSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
            CFMachPortInvalidate(tap)
            eventTap = nil
            eventSource = nil
            swallowedReturn = false
            enabledItem?.state = .off
            statusItem?.button?.title = "Arc AX"
            result("disabled")
            return
        }
    }

    private func recoverHandling() {
        guard preferences.bool(forKey: "handlingEnabled"), Date() >= nextRecovery else { return }
        nextRecovery = Date().addingTimeInterval(5)
        if let tap = eventTap {
            let trusted = AXIsProcessTrusted()
            if CGEvent.tapIsEnabled(tap: tap) != trusted {
                CGEvent.tapEnable(tap: tap, enable: trusted)
                swallowedReturn = false
            }
            enabledItem?.state = CGEvent.tapIsEnabled(tap: tap) ? .on : .off
            statusItem?.button?.title = CGEvent.tapIsEnabled(tap: tap) ? "Arc ↩" : "Arc AX !"
        } else {
            enableHandling(prompt: false)
        }
        refreshControls()
    }

    private func enableHandling(prompt: Bool) {
        guard AXIsProcessTrusted() else {
            if prompt { requestPermission() }
            if lastOutcome != "accessibility-denied" { result("accessibility-denied") }
            return
        }
        let target = NSAppleEventDescriptor(bundleIdentifier: "company.thebrowser.Browser")
        guard AEDeterminePermissionToAutomateTarget(target.aeDesc, AEEventClass(typeWildCard),
                                                  AEEventID(typeWildCard), prompt) == noErr else {
            if lastOutcome != "automation-denied" { result("automation-denied") }
            return
        }
        let mask = (CGEventMask(1) << CGEventType.keyDown.rawValue) | (CGEventMask(1) << CGEventType.keyUp.rawValue)
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                         options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, context in
            guard let context = context else { return Unmanaged.passUnretained(event) }
            return Unmanaged<Helper>.fromOpaque(context).takeUnretainedValue().handle(type, event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
            result("event-tap-denied")
            return
        }
        eventTap = tap
        eventSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), eventSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        enabledItem?.state = .on
        statusItem?.button?.title = "Arc ↩"
        result("enabled")
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            result("event-tap-disabled")
            enabledItem?.state = .off
            statusItem?.button?.title = "Arc AX !"
            return Unmanaged.passUnretained(event)
        }
        guard event.getIntegerValueField(.eventSourceUserData) != syntheticMarker else { return Unmanaged.passUnretained(event) }
        let key = event.getIntegerValueField(.keyboardEventKeycode)
        guard key == 36 || key == 76 else { return Unmanaged.passUnretained(event) }
        if type == .keyUp, swallowedReturn { swallowedReturn = false; return nil }
        guard type == .keyDown, event.flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift]).isEmpty,
              let field = commandField(), let url = targetURL(field) else { return Unmanaged.passUnretained(event) }
        if pending || (swallowedReturn && event.getIntegerValueField(.keyboardEventAutorepeat) != 0) { return nil }
        pending = true
        swallowedReturn = true
        DispatchQueue.main.async { [weak self] in self?.route(url, field: field, key: CGKeyCode(key)) }
        return nil
    }

    private func postKey(_ key: CGKeyCode) {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)
            event?.setIntegerValueField(.eventSourceUserData, value: syntheticMarker)
            event?.post(tap: .cghidEventTap)
        }
    }

    private func route(_ url: String, field: AXUIElement, key: CGKeyCode) {
        defer { pending = false }
        guard let current = commandField(), CFEqual(current, field), targetURL(current) == url else {
            result("focus-changed-no-action")
            return
        }
        do {
            guard let resource = Bundle.main.url(forResource: "open-url", withExtension: "applescript") else {
                result("script-missing")
                return
            }
            let literal = url.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
            let source = try String(contentsOf: resource, encoding: .utf8)
                .replacingOccurrences(of: "on run arguments", with: "on routeURL(arguments)")
                .replacingOccurrences(of: "end run", with: "end routeURL")
                + "\nrouteURL({\"\(literal)\", \"window\", \"reuse-only\"})\n"
            guard let script = NSAppleScript(source: source) else { result("script-compile-failed"); return }
            var error: NSDictionary?
            let answer = script.executeAndReturnError(&error)
            guard error == nil else { result("automation-failed-no-retry"); return }
            if answer.stringValue == "reused" {
                if let current = commandField(), CFEqual(current, field), targetURL(current) == url { postKey(53) }
                result("reused")
            } else if answer.stringValue == "not-found" {
                // Replay only while the same field still contains the same URL.
                // Never send Return into a different focus after async work.
                if let current = commandField(), CFEqual(current, field), targetURL(current) == url {
                    postKey(key)
                    result("not-found-native-return")
                } else { result("focus-changed-no-action") }
            } else { result("unexpected-result-no-retry") }
        } catch {
            result("script-read-failed")
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "Arc AX"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "仅处理 Arc 搜索框的完整 HTTP(S) 网址", action: nil, keyEquivalent: ""))
        let handling = NSMenuItem(title: "启用搜索框回车去重", action: #selector(toggleHandling), keyEquivalent: "")
        handling.target = self
        menu.addItem(handling)
        enabledItem = handling
        let permission = NSMenuItem(title: "请求辅助功能授权…", action: #selector(requestPermission), keyEquivalent: "")
        permission.target = self
        menu.addItem(permission)
        let controls = NSMenuItem(title: "显示控制窗口…", action: #selector(showControls), keyEquivalent: "")
        controls.target = self
        menu.addItem(controls)
        let quit = NSMenuItem(title: "退出程序", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        item.menu = menu
        statusItem = item
        preferences.register(defaults: ["handlingEnabled": true])
        recoverHandling()
        capture()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.recoverHandling()
            self?.capture()
            self?.refreshControls()
        }
        if !CommandLine.arguments.contains("--background") { showControls() }
    }

    @objc private func requestPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func capture() {
        let active = eventTap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false
        var result: [String: Any] = ["mode": active ? "command-bar-return" : "diagnostic-only",
                                     "accessibilityTrusted": AXIsProcessTrusted(),
                                     "handlingRequested": preferences.bool(forKey: "handlingEnabled"),
                                     "eventTapEnabled": active]
        let front = NSWorkspace.shared.frontmostApplication
        result["arcFrontmost"] = front?.bundleIdentifier == "company.thebrowser.Browser"
        if AXIsProcessTrusted(), front?.bundleIdentifier == "company.thebrowser.Browser", let front = front {
            let application = AXUIElementCreateApplication(front.processIdentifier)
            if var current = elementAttribute(application, kAXFocusedUIElementAttribute) {
                var ancestry: [[String: Any]] = []
                for _ in 0..<10 {
                    ancestry.append(structuralDescription(current))
                    guard let parent = elementAttribute(current, kAXParentAttribute) else { break }
                    current = parent
                }
                result["focusedAncestry"] = ancestry
            } else {
                result["focusedElementUnavailable"] = true
            }
        }
        do {
            let data = try JSONSerialization.data(withJSONObject: result, options: [.sortedKeys, .prettyPrinted])
            guard data != previous else { return }
            try FileManager.default.createDirectory(at: stateDirectory, withIntermediateDirectories: true,
                                                   attributes: [.posixPermissions: 0o700])
            try data.write(to: receiptURL, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: receiptURL.path)
            previous = data
        } catch {
            // Do not log focus-related objects on diagnostic write failure.
            statusItem?.button?.title = "Arc AX !"
        }
    }
}

let application = NSApplication.shared
let delegate = Helper()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()

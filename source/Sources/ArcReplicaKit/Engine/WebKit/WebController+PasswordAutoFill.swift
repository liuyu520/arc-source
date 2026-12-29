import AppKit
import WebKit

extension WebController {
    /// AppKit supplies and localizes these items when it installs the Edit menu.
    static var systemPasswordsItem: NSMenuItem? {
        guard
            let edit = NSApp.mainMenu?.items.compactMap(\.submenu).first(where: {
                $0.items.contains { $0.action == #selector(NSText.paste(_:)) }
            })
        else { return nil }
        let appKit = Bundle(for: NSApplication.self)
        let autoFill = appKit.localizedString(forKey: "AutoFill", value: nil, table: "InputManager")
        let passwords = appKit.localizedString(forKey: "Passwords…", value: nil, table: "InputManager")
        return edit.item(withTitle: autoFill)?.submenu?.item(withTitle: passwords)
    }

    func focusLoginField() async -> Bool {
        await waitUntilLive()
        let focused = await invokeWebScript(on: web,
            Self.loginFields + #"""
                const {root, active, user, password} = context();
                if (active instanceof HTMLIFrameElement) return true;
                if (active instanceof HTMLInputElement) return role(active) !== null;
                if (active?.isContentEditable || active instanceof HTMLTextAreaElement) return false;
                const target = user || password;
                if (!target) return false;
                target.focus();
                return root.activeElement === target;
                """#, contentWorld: .defaultClient)
        return focused as? Bool == true
    }

    func chooseSystemPassword() async {
        await waitUntilLive()
        guard !isChoosingPassword, !isDisposed, let window = web.window, window.isKeyWindow,
            !web.isHiddenOrHasHiddenAncestor, store?.palette == nil
        else { return }
        isChoosingPassword = true
        defer { isChoosingPassword = false }
        let documentURL = web.url
        let started = ProcessInfo.processInfo.systemUptime
        if let focused = Self.focused(in: window) {
            guard focused === self else { return }
        } else if !window.makeFirstResponder(web) {
            return
        }
        let fieldReady = await focusLoginField()
        let stillFocused: @MainActor () -> Bool = {
            !self.isDisposed && self.web.window === window && window.isKeyWindow
                && Self.focused(in: window) === self && !self.web.isHiddenOrHasHiddenAncestor
                && self.web.url == documentURL && self.store?.palette == nil
        }
        guard stillFocused() else { return }
        guard fieldReady else {
            store?.message = "请先点一下网页中的用户名或当前密码框。"
            return
        }
        guard let item = Self.systemPasswordsItem, let menu = item.menu else {
            store?.message = "当前系统未提供“密码…”快捷入口。可以在“编辑 → 自动填充”中查看可用选项。"
            return
        }
        // WebKit validates the editor while AppKit tracks its menu. Press the real
        // item once it is enabled. The account selection belongs to the system.
        menu.supermenu?.update()
        menu.update()
        let settled = await invokeWebScript(on: web,
            """
            const field = document.activeElement;
            return await new Promise(resolve => {
              const timeout = setTimeout(() => resolve(false), 500);
              requestAnimationFrame(() => requestAnimationFrame(() => {
                clearTimeout(timeout);
                resolve(document.hasFocus() && field === document.activeElement);
              }));
            });
            """, contentWorld: .defaultClient)
        guard settled as? Bool == true, stillFocused(), ProcessInfo.processInfo.systemUptime - started < 2
        else { return }
        let deadline = ProcessInfo.processInfo.systemUptime + 1.5
        let press: @MainActor @Sendable (Timer) -> Void = { timer in
            guard stillFocused() else {
                timer.invalidate()
                menu.cancelTracking()
                return
            }
            menu.update()
            if item.isEnabled, menu.highlightedItem === item {
                timer.invalidate()
                _ = item.accessibilityPerformPress()
            } else if ProcessInfo.processInfo.systemUptime >= deadline {
                timer.invalidate()  // Leave the native menu available for keyboard or mouse selection.
            }
        }
        let timer = Timer(timeInterval: 0.05, repeats: true) { timer in
            MainActor.assumeIsolated { press(timer) }
        }
        RunLoop.main.add(timer, forMode: .eventTracking)
        defer { timer.invalidate() }
        let visible = web.visibleRect
        menu.popUp(positioning: item, at: NSPoint(x: visible.midX, y: visible.midY), in: web)
    }
}

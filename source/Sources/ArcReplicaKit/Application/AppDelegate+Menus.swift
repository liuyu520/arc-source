import AppKit
import ArcReplicaDesign

extension AppDelegate {
    func installMenu() {
        let bar = NSMenu()
        func menu(_ title: String) -> NSMenu {
            let item = NSMenuItem()
            let result = NSMenu(title: title)
            item.submenu = result
            bar.addItem(item)
            return result
        }
        func populate(_ section: BrowserCommandDefinition.Section, _ target: NSMenu) {
            for command in BrowserCommands.definitions where command.section == section {
                let item = command.menuItem(in: store.state, target: self, action: #selector(executeBrowserCommand(_:)))
                item.representedObject = command.id.rawValue
                target.addItem(item)
            }
        }
        let app = menu(AppIdentity.current.displayName)
        populate(.application, app)
        app.addItem(.separator())
        app.addItem(
            NSMenuItem(
                title: "退出 \(AppIdentity.current.displayName)",
                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        populate(.file, menu("文件"))
        let edit = menu("编辑")
        for (title, action, key) in [
            ("撤销", "undo:", "z"), ("剪切", "cut:", "x"), BrowserCommands.copySelection, ("粘贴", "paste:", "v"),
            ("全选", "selectAll:", "a"),
        ] {
            edit.addItem(NSMenuItem(title: title, action: Selector(action), keyEquivalent: key))
        }
        populate(.passwords, menu(BrowserCommands.passwordMenuTitle))
        populate(.view, menu("视图"))
        populate(.browser, menu("浏览"))
        let spaces = menu("Spaces")
        for i in 0..<9 {
            let item = NSMenuItem(
                title: store.state.spaces.indices.contains(i)
                    ? store.state.spaces[i].title : "Space \(i + 1)", action: #selector(selectSpace(_:)),
                keyEquivalent: String(i + 1))
            item.target = self
            item.tag = i
            spaces.addItem(item)
        }
        let windows = menu("窗口")
        windows.addItem(
            NSMenuItem(title: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))
        // AppKit adds AutoFill and other system commands when it installs a populated Edit menu.
        NSApp.mainMenu = bar
        NSApp.windowsMenu = windows
    }
    @objc func executeBrowserCommand(_ item: NSMenuItem) {
        guard let command = item.browserCommand else { return }
        if let little = littleWindows.session(for: NSApp.keyWindow) {
            if little.performTabCommand(command) { return }
            if command == .address {
                little.focusRequest &+= 1
                return
            }
            if let action = little.controller.pageAction(command) {
                if action.enabled { action.perform() }
                return
            }
            if [.settings, .library, .history, .downloads, .restore].contains(command) {
                store.commandHost.revealMainWindow()
            }
        }
        guard command == .toggleSidebar, let event = NSApp.currentEvent,
            BrowserShortcut(key: item.keyEquivalent, modifiers: item.keyEquivalentModifierMask).matches(event)
        else {
            store.perform(command)
            return
        }
        // Use press times so queued keys keep their spacing even when the UI thread is busy.
        if let lastSidebarShortcutTime, event.timestamp - lastSidebarShortcutTime < 0.25 { return }
        if store.perform(command) { lastSidebarShortcutTime = event.timestamp }
    }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if let command = item.browserCommand {
            if let little = littleWindows.session(for: NSApp.keyWindow) {
                if command == .address { return true }
                if command == .nextTab && !little.isPrivate { return little.tabs.count > 1 }
                if let action = little.controller.pageAction(command) { return action.enabled }
                switch command {
                case .littleArc, .privateWindow, .newTab, .closeWindow, .closeTab, .toggleWebInspector,
                    .settings, .library, .downloads, .history, .restore, .fillPassword, .systemFillPassword:
                    break
                default: return false // Never modify the selected sidebar tab behind a Little window.
                }
            }
            return store.canPerform(command)
        }
        if item.action == #selector(selectSpace(_:)) {
            if let little = littleWindows.session(for: NSApp.keyWindow), !little.isPrivate {
                let index = item.tag == 8 ? little.tabs.count - 1 : item.tag
                item.title = little.tabs.indices.contains(index) ? little.tabs[index].title : "标签页 \(item.tag + 1)"
                return little.tabs.indices.contains(index)
            }
            item.title = store.state.spaces.indices.contains(item.tag) ? store.state.spaces[item.tag].title : "Space \(item.tag + 1)"
            return store.state.spaces.indices.contains(item.tag)
        }
        return true
    }
}

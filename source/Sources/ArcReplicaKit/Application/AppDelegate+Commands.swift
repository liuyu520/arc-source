import AppKit

extension AppDelegate {
    func routeBrowserInput(_ event: NSEvent) -> NSEvent? {
        if event.type != .keyDown {
            // Release sidebar typing on the click, before WebKit updates the first responder.
            if event.window === window, KeyboardFocus.clickTargetsPageOrField(event) {
                store.releaseSidebarTyping()
            }
            return event
        }
        if let little = littleWindows.session(for: event.window ?? NSApp.keyWindow),
            little.window.attachedSheet == nil, NSApp.modalWindow == nil
        {
            if BrowserShortcut(key: "o").matches(event), let space = little.selected.destination(in: store.state) {
                if !event.isARepeat { little.promote(to: space.id) }
                return nil
            }
            if !little.isPrivate {
                for id in [BrowserCommandID.newTab, .closeTab, .nextTab] {
                    let key = BrowserCommands.definition(id).effectiveShortcut(in: store.state)
                    if key.matches(event) {
                        if !event.isARepeat || id == .nextTab { little.performTabCommand(id) }
                        return nil
                    }
                }
                if event.keyCode == 48,
                    event.modifierFlags.intersection([.command, .control, .option, .shift]) == [.control, .shift]
                {
                    little.cycle(-1)
                    return nil
                }
                if let key = event.charactersIgnoringModifiers, let number = Int(key), (1...9).contains(number),
                    BrowserShortcut(key: key).matches(event)
                {
                    little.selectNumber(number)
                    return nil
                }
            }
        }
        if BrowserShortcut(key: "s").matches(event)
            || BrowserShortcut(key: "s", modifiers: [.command, .shift]).matches(event)
        {
            // Web Inspector handles Save / Save As even in its detached window.
            // Give the configured menu command first use, then consume an unbound save shortcut.
            if let target = event.window ?? NSApp.keyWindow,
                target.sheetParent == nil, target.attachedSheet == nil, NSApp.modalWindow == nil
            {
                _ = NSApp.mainMenu?.performKeyEquivalent(with: event)
            }
            return nil
        }
        guard event.window === window else { return event }
        if store.showFind, event.keyCode == 53, store.palette == nil, store.peek == nil,
            window.attachedSheet == nil, NSApp.modalWindow == nil,
            event.modifierFlags.intersection([.command, .control, .shift]).isEmpty,
            (window.firstResponder as? NSTextView)?.hasMarkedText() != true,
            store.pageFind.fieldFocused || WebController.focused(in: window) === store.cachedActiveController
        {
            store.pageFind.dismiss(restore: event.modifierFlags.contains(.option))
            return nil
        }
        if window.attachedSheet == nil, NSApp.modalWindow == nil, store.performWebsiteShortcut(event) { return nil }
        if store.performExtensionShortcut(event) || store.consumeTypeTravel(event) { return nil }
        return event
    }

    @objc func selectSpace(_ item: NSMenuItem) {
        if let little = littleWindows.session(for: NSApp.keyWindow), !little.isPrivate {
            little.selectNumber(item.tag + 1)
            return
        }
        if store.state.spaces.indices.contains(item.tag) {
            store.switchSpace(store.state.spaces[item.tag].id)
        }
    }
    func showLittle() {
        if let little = littleWindows.session(for: NSApp.keyWindow), !little.isPrivate {
            little.newTab()
        } else {
            littleWindows.open(store: store)
        }
    }
    func showPrivate() {
        littleWindows.open(store: store, privateSession: true)
    }
}

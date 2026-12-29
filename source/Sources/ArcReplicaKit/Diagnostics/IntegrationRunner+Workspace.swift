import AppKit
import ArcReplicaCore
import WebKit

extension IntegrationRunner {
    static func checkWorkspace(
        stage: String, fixture: String, store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void
    ) async throws {
        let homePage = fixture + "/two"
        let article = fixture + "/one?workspace=work"
        let referenceQuery = "workspace=reference&label=two%20words%2Bmore"
        let reference = fixture + "/two?" + referenceQuery + "#part--2"
        guard let home = store.state.spaces.first, let work = store.state.spaces.dropFirst().first,
            let url = URL(string: fixture), url.host == "127.0.0.1", url.scheme == "http",
            store.integrationVaultService != nil
        else { throw StateError.invalid("Expected a temporary WebKit session and a loopback fixture") }

        func require(
            _ name: String, _ passed: Bool, expected: String? = nil, observed: String? = nil
        ) throws {
            guard passed else {
                throw RecordedCheckFailure(
                    name: name, expected: expected, observed: observed,
                    error: Self.observation(expected: expected, observed: observed))
            }
            check(name, true)
        }
        func shortcut(_ key: String, _ modifiers: NSEvent.ModifierFlags = .command) throws {
            guard RuntimeUIRunner.performCommandKey(key, modifiers: modifiers)
            else { throw StateError.invalid("Workspace menu did not handle key \(key) with \(modifiers)") }
        }
        func menu(_ command: BrowserCommandID) throws {
            for menu in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
                let index = menu.indexOfItem(withRepresentedObject: command.rawValue)
                guard index >= 0 else { continue }
                menu.update()
                guard menu.item(at: index)?.isEnabled == true else { break }
                menu.performActionForItem(at: index)
                return
            }
            throw StateError.invalid("Menu command unavailable: \(command.rawValue)")
        }
        func submit(_ address: String, replacing current: String? = nil) async throws {
            if current == nil { try shortcut("t") } else { try shortcut("l") }
            guard await RuntimeUIRunner.submitPalette(address, expecting: current ?? "", in: window)
            else { throw StateError.invalid("Command field failed to focus or show the expected address") }
        }
        func showing(_ address: String, _ title: String) async -> Bool {
            await waitFor {
                guard let page = store.cachedActiveController as? WebController else { return false }
                return window.attachedSheet == nil && store.palette == nil
                    && store.selectedTab?.url == address && page.web.window === window
                    && !page.web.isHiddenOrHasHiddenAncestor && !page.web.isLoading
                    && page.web.url?.absoluteString == address && page.web.title == title
            }
        }
        func press(_ title: String, identifier: String? = nil, in target: NSWindow) async throws {
            guard await RuntimeUIRunner.press(title, identifier: identifier, in: target) else {
                throw StateError.invalid("Missing or inactive button: \(identifier ?? title)")
            }
        }
        func addressEditor(expecting url: String) async throws -> NSTextView {
            guard
                await RuntimeUIRunner.clickButton(BrowserCommands.definition(.editAddress).title, in: window)
            else { throw StateError.invalid("Could not click Edit beside the address bar") }
            guard
                await waitFor({
                    guard let editor = window.firstResponder as? NSTextView else { return false }
                    return editor.isEditable && !editor.isFieldEditor && editor.string == url
                }), let editor = window.firstResponder as? NSTextView
            else {
                let responder = window.firstResponder.map { String(describing: type(of: $0)) } ?? "nil"
                throw StateError.invalid(
                    "Expected a focused multiline editor with the full URL, responder=\(responder)")
            }
            return editor
        }
        func librarySheet() async throws -> NSWindow {
            guard await waitFor({ window.attachedSheet != nil }), let sheet = window.attachedSheet
            else { throw StateError.invalid("Library sheet did not open") }
            return sheet
        }
        func hasText(_ text: String, in target: NSWindow) -> Bool {
            RuntimeUIRunner.control(text, role: .staticText, in: target) != nil
        }
        let selectedScenario = Self.requestedScenario()
        if let selectedScenario {
            let allowed = stage == "reopen" ? ["reopen"] : Self.browseScenarios
            guard allowed.contains(selectedScenario) else {
                throw StateError.invalid("Unknown workspace scenario: \(selectedScenario)")
            }
        }
        func include(_ name: String) -> Bool {
            guard stage == "browse", let selectedScenario else { return true }
            guard let stop = Self.browseScenarios.firstIndex(of: selectedScenario),
                let index = Self.browseScenarios.firstIndex(of: name)
            else { return false }
            return index <= stop
        }

        window.makeKeyAndOrderFront(nil)
        switch stage {
        case "browse":
            let first = fixture + "/one?q=daily%20reading"
            // Route a real keyword search to the local HTTP fixture.
            store.change { $0.profiles[0].searchURLTemplate = fixture + "/one?q={searchTerms}" }
            var firstID: UUID?
            if include("command-bar") {
                try await submit("daily reading")
                try require(
                    "Command-T searches the configured engine and opens the result in Today",
                    await showing(first, "Fixture One") && store.selectedTab?.location == .today
                        && store.state.tabs.count == 1)
                let expectedAddress = "127.0.0.1" + (url.port.map { ":\($0)" } ?? "")
                try require("The address bar shows the loopback IP and port", await waitFor {
                    let readValue: (() -> Any?)? = RuntimeUIRunner.control(
                        BrowserCommands.definition(.address).title, role: .button, in: window)?.accessibilityValue
                    return readValue?() as? String == expectedAddress
                })
                firstID = store.selectedTab?.id
                try await submit(homePage, replacing: first)
                try require(
                    "Typing in Command-L replaces the URL in the same tab",
                    await showing(homePage, "Fixture Two") && store.selectedTab?.id == firstID
                        && store.state.tabs.count == 1)
                try await press(
                    BrowserCommands.definition(.back).title, identifier: InterfaceID.command(.back),
                    in: window)
                try require("Toolbar Back returns to the first document", await showing(first, "Fixture One"))
                try await press(
                    BrowserCommands.definition(.forward).title, identifier: InterfaceID.command(.forward),
                    in: window)
                try require(
                    "Toolbar Forward returns to the second document", await showing(homePage, "Fixture Two"))
                try shortcut("t")
                guard await waitFor({ RuntimeUIRunner.paletteEditor(in: window) != nil }),
                    let editor = RuntimeUIRunner.paletteEditor(in: window), let firstID,
                    let page = store.cachedActiveController as? WebController
                else { throw StateError.invalid("Missing command editor or fixture page") }
                let resultID = "command-result-" + firstID.uuidString
                editor.insertText("retitled fixture", replacementRange: editor.selectedRange())
                try require("A command query initially has no matching tab", await waitFor {
                    RuntimeUIRunner.control("command-result-navigate", role: .button, in: window) != nil
                        && RuntimeUIRunner.control(resultID, role: .button, in: window) == nil
                })
                _ = try await page.web.evaluateJavaScript("document.title = 'Retitled Fixture'")
                try require("The open command bar picks up a new page title without retyping", await waitFor {
                    RuntimeUIRunner.control(resultID, role: .button, in: window) != nil
                })
                _ = try await page.web.evaluateJavaScript("document.title = 'Fixture Two'")
                try require("The open command bar removes a stale title match", await waitFor {
                    RuntimeUIRunner.control(resultID, role: .button, in: window) == nil
                })
                try shortcut("l")
                try require("Command-L replaces the open search with the current address", await waitFor {
                    RuntimeUIRunner.paletteEditor(in: window)?.string == homePage
                })
                try shortcut("t")
                try require("Command-T replaces the address with a fresh, focused search", await waitFor {
                    RuntimeUIRunner.paletteEditor(in: window)?.string == ""
                })
                RuntimeUIRunner.sendKey("\u{1b}", code: 53, to: window)
                try require("Escape returns to the same retitled tab", await showing(homePage, "Fixture Two"))
            }

            if include("reload-and-find") {
                guard let page = store.cachedActiveController as? WebController else {
                    throw StateError.invalid("Missing active page before reload")
                }
                _ = try await page.web.evaluateJavaScript("document.title = 'Before reload'")
                guard await waitFor({ page.web.title == "Before reload" }) else {
                    throw StateError.invalid("Reload marker did not reach the visible document")
                }
                try shortcut("r")
                try require(
                    "Command-R reloads the document in place",
                    await showing(homePage, "Fixture Two") && store.selectedTab?.id == firstID)

                try shortcut("f")
                for (query, missing) in [("missing-workspace-text", true), ("integration fixture", false)] {
                    guard
                        await waitFor({
                            store.showFind && (window.firstResponder as? NSTextView)?.isFieldEditor == true
                        }),
                        RuntimeUIRunner.replaceFocusedText(query, in: window)
                    else { throw StateError.invalid("Command-F did not focus an editable find field") }
                    RuntimeUIRunner.sendKey("\r", code: 36, to: window)
                    try require(
                        missing
                            ? "Find reports a missing phrase" : "Find locates text in the current document",
                        await waitFor { hasText("无结果", in: window) == missing && store.showFind })
                }
                try require(
                    "The page can take focus while Find stays open",
                    window.makeFirstResponder(page.web) && store.showFind && WebController.focused(in: window) === page)
                try shortcut("f")
                try require(
                    "Command-F refocuses the open find field and keeps its query",
                    await waitFor {
                        guard let editor = window.firstResponder as? NSTextView else { return false }
                        return store.showFind && editor.isFieldEditor && editor.string == "integration fixture"
                    })
                try await press("关闭查找", in: window)
                try shortcut("d")
                try require(
                    "Command-D pins the current page",
                    store.selectedTab?.id == firstID
                        && store.selectedTab?.location == .pinned && store.selectedTab?.pinnedURL == homePage)
            }

            var articlePage: WebController?
            var referencePage: WebController?
            var initialReference = ""
            if include("second-space") {
                try await press("切换到 \(work.title)", in: window)
                try require(
                    "The second Space opens with its own empty sidebar",
                    await waitFor {
                        store.state.currentSpaceID == work.id && store.visibleTabs.isEmpty
                            && RuntimeUIRunner.control("Fixture Two", role: .button, in: window) == nil
                    })
                try require("An empty Space has no Web Inspector command target", !store.canPerform(.toggleWebInspector))
                try require(
                    "Edit address is disabled in an empty Space",
                    await waitFor {
                        RuntimeUIRunner.control(
                            BrowserCommands.definition(.editAddress).title, role: .button, in: window)?
                            .isAccessibilityEnabled?() == false
                    })
                try await submit(article)
                try require(
                    "New tabs belong to the active Space",
                    await showing(article, "Fixture One")
                        && store.selectedTab?.spaceID == work.id)
                articlePage = store.cachedActiveController as? WebController
                initialReference =
                    fixture + "/two?label=" + String(repeating: "two%20words-", count: 12) + "#top"
                try await submit(initialReference)
                try require(
                    "A second address opens a separate Today tab",
                    await showing(initialReference, "Fixture Two")
                        && store.visibleTabs.count == 2)
                referencePage = store.cachedActiveController as? WebController
                try menu(.split)
                try require(
                    "Split View mounts both reading tabs in the same window",
                    await waitFor {
                        store.secondaryTab?.url == article && articlePage?.web.window === window
                            && referencePage?.web.window === window
                            && articlePage?.renderView.superview is WebPageHost
                            && referencePage?.renderView.superview is WebPageHost
                            && store.selectedTab?.url == initialReference
                    })
                guard let articlePage, let referencePage,
                    let inspector = WebInspector(for: articlePage.web),
                    let other = WebInspector(for: referencePage.web)
                else { throw StateError.invalid("Could not focus the secondary pane for Web Inspector") }
                try await clickElement("note", in: articlePage)
                let focused = await waitForDocument(
                    "document.hasFocus() && document.activeElement.id === 'note'", in: articlePage.web)
                try require("The secondary pane owns keyboard focus before inspection",
                            focused && WebController.focused(in: window) === articlePage)
                // A page that claims Save should never see the shortcut, even after a remap.
                _ = try await articlePage.web.evaluateJavaScript("""
                    window.addEventListener("keydown", event => {
                        if (event.metaKey && event.key.toLowerCase() === "s") {
                            document.body.dataset.sawSave = "yes";
                            event.preventDefault();
                        }
                    }, true);
                    """)
                let sidebarBefore = store.state.sidebarVisible
                // Timestamp the presses independently of WebKit replies and test-runner scheduling.
                let firstPress = ProcessInfo.processInfo.systemUptime - 1
                RuntimeUIRunner.sendKey("s", code: 1, to: window, modifiers: .command, queued: true, timestamp: firstPress)
                try require("The first Command-S immediately toggles the sidebar",
                            await waitFor { store.state.sidebarVisible != sidebarBefore })
                RuntimeUIRunner.sendKey("s", code: 1, to: window, modifiers: .command, queued: true,
                                        timestamp: firstPress + 0.20)
                RuntimeUIRunner.sendKey("s", code: 1, to: window, queued: true)
                try require("A second Command-S within 250 ms is consumed and plain s still reaches the field",
                            await waitForDocument("document.activeElement.value.endsWith('s') && !document.body.dataset.sawSave",
                                                  in: articlePage.web) && store.state.sidebarVisible != sidebarBefore)
                RuntimeUIRunner.sendKey("s", code: 1, to: window, modifiers: .command, queued: true, isARepeat: true,
                                        timestamp: firstPress + 0.25)
                RuntimeUIRunner.sendKey("s", code: 1, to: window, queued: true)
                try require("Holding Command-S still toggles only once after the throttle interval",
                            await waitForDocument("document.activeElement.value.endsWith('ss')", in: articlePage.web)
                                && store.state.sidebarVisible != sidebarBefore)
                store.setShortcut(command: .toggleSidebar, key: "b", modifiers: [.option, .command])
                RuntimeUIRunner.sendKey("s", code: 1, to: window, modifiers: .command, queued: true)
                RuntimeUIRunner.sendKey("S", code: 1, to: window, modifiers: [.command, .shift], queued: true)
                RuntimeUIRunner.sendKey("x", code: 7, to: window, queued: true)
                try require("Remapping the sidebar leaves both save shortcuts unavailable to the page",
                            await waitForDocument("document.activeElement.value.endsWith('sx') && !document.body.dataset.sawSave",
                                                  in: articlePage.web) && store.state.sidebarVisible != sidebarBefore)
                RuntimeUIRunner.sendKey("b", code: 11, to: window, modifiers: [.option, .command], queued: true,
                                        timestamp: firstPress + 0.25)
                try require("The customized sidebar shortcut works 250 ms after the accepted press",
                            await waitFor { store.state.sidebarVisible == sidebarBefore })
                RuntimeUIRunner.sendKey("b", code: 11, to: window, modifiers: [.option, .command], queued: true,
                                        timestamp: firstPress + 0.45)
                RuntimeUIRunner.sendKey("y", code: 16, to: window, queued: true)
                try require("Rapid presses of the customized shortcut are throttled too",
                            await waitForDocument("document.activeElement.value.endsWith('xy')", in: articlePage.web)
                                && store.state.sidebarVisible == sidebarBefore)
                store.undoSettingsChange()
                RuntimeUIRunner.sendKey("i", code: 34, to: window, modifiers: [.option, .command], queued: true)
                let surface = articlePage.web.superview as? PageSurfaceView
                let opened = await waitFor {
                    inspector.isVisible && !other.isVisible
                        && (surface?.dockedInspector != nil
                            || NSApp.keyWindow.flatMap { WebInspector(detachedIn: $0) }?.isVisible == true)
                }
                try require("Option-Command-I opens Web Inspector for the focused split pane", opened,
                            expected: "secondary visible, selected closed",
                            observed: "secondary visible=\(inspector.isVisible), selected visible=\(other.isVisible)")
                if let surface, let docked = surface.dockedInspector {
                    articlePage.notePagePresented()
                    surface.layoutSubtreeIfNeeded()
                    try require("The docked inspector and its page share the pane without overlap",
                                !docked.frame.isEmpty && !articlePage.web.frame.intersects(docked.frame),
                                observed: "page \(articlePage.web.frame), inspector \(docked.frame)")
                } else {
                    try require("The detached inspector owns the key window",
                                await waitFor {
                                    NSApp.keyWindow.flatMap { WebInspector(detachedIn: $0) }?.isVisible == true
                                })
                }
                guard let keyWindow = NSApp.keyWindow else { throw StateError.invalid("Inspector lost key window") }
                let inspectorWeb = surface?.dockedInspector
                    ?? RuntimeUIRunner.firstMatch(in: keyWindow.contentView) { $0 as? WKWebView }
                guard let inspectorWeb, !(inspectorWeb is PageWebView), keyWindow.makeFirstResponder(inspectorWeb)
                else { throw StateError.invalid("Could not focus Web Inspector") }
                RuntimeUIRunner.sendKey("s", code: 1, to: keyWindow, modifiers: .command, queued: true,
                                        timestamp: firstPress + 0.50)
                try require("Command-S toggles the sidebar while Web Inspector has focus",
                            await waitFor { store.state.sidebarVisible != sidebarBefore && keyWindow.attachedSheet == nil })
                RuntimeUIRunner.sendKey("s", code: 1, to: keyWindow, modifiers: .command, queued: true,
                                        timestamp: firstPress + 0.75)
                try require("Command-S restores the sidebar without opening a save panel",
                            await waitFor { store.state.sidebarVisible == sidebarBefore && keyWindow.attachedSheet == nil })
                RuntimeUIRunner.sendKey("i", code: 34, to: keyWindow, modifiers: [.option, .command], queued: true)
                try require("Option-Command-I closes the same inspector",
                            await waitFor {
                                !inspector.isVisible && !other.isVisible
                                    && articlePage.web.frame == articlePage.web.superview?.bounds
                            })
                store.setShortcut(command: .toggleWebInspector, key: "j", modifiers: [.option, .command])
                try require("Inspect Element shows the customized shortcut and opens the clicked pane's inspector",
                            await inspectElement(in: articlePage, inspector: inspector, shortcut: "⌥⌘J") && !other.isVisible)
                try require("Remapping Web Inspector releases its default shortcut",
                            !RuntimeUIRunner.performCommandKey("i", modifiers: [.option, .command]))
                guard let inspectorWindow = NSApp.keyWindow else { throw StateError.invalid("Missing inspector window") }
                RuntimeUIRunner.sendKey("j", code: 38, to: inspectorWindow, modifiers: [.option, .command], queued: true)
                try require("The customized shortcut closes an inspector opened by right-click",
                            await waitFor {
                                !inspector.isVisible && !other.isVisible && surface?.dockedInspector == nil
                                    && window.isKeyWindow
                            })
                store.undoSettingsChange()
                try await clickElement("note", in: referencePage)
                try require("The selected page accepts a click after Web Inspector closes",
                            await waitForDocument("document.hasFocus() && document.activeElement.id === 'note'",
                                                  in: referencePage.web))
            }

            if include("address-editor") {
                let originalEditor = try await addressEditor(expecting: initialReference)
                let last = (initialReference as NSString).length - 1
                let firstRect = originalEditor.firstRect(
                    forCharacterRange: NSRange(location: 0, length: 1), actualRange: nil)
                let lastRect = originalEditor.firstRect(
                    forCharacterRange: NSRange(location: last, length: 1), actualRange: nil)
                try require(
                    "The focused editor wraps the full URL across visible lines",
                    firstRect.height > 0 && lastRect.height > 0 && firstRect.midY > lastRect.midY)
                let cleared = RuntimeUIRunner.replaceFocusedText("  ", in: window)
                try require(
                    "A blank address cannot be submitted",
                    await waitFor {
                        cleared
                            && RuntimeUIRunner.control("前往", role: .button, in: window)?
                                .isAccessibilityEnabled?() == false
                    })
                RuntimeUIRunner.sendKey("\u{1b}", code: 53, to: window)
                try require(
                    "Escape discards the address draft", await showing(initialReference, "Fixture Two"))

                let editor = try await addressEditor(expecting: initialReference)
                let prefix = fixture + "/two?"
                guard RuntimeUIRunner.replaceFocusedText(prefix, in: window) else {
                    throw StateError.invalid("Could not replace the focused address text")
                }
                RuntimeUIRunner.sendKey("\r", code: 36, to: window)
                try require(
                    "Return inserts a line break without navigating",
                    await waitFor {
                        editor.string == prefix + "\n" && store.selectedTab?.url == initialReference
                    })
                editor.insertText(referenceQuery + "#part", replacementRange: editor.selectedRange())
                RuntimeUIRunner.sendKey("-", code: 27, to: window)
                RuntimeUIRunner.sendKey("-", code: 27, to: window)
                RuntimeUIRunner.sendKey("2", code: 19, to: window)
                RuntimeUIRunner.sendKey("\r", code: 36, to: window, modifiers: .command)
                try require(
                    "Command-Return opens the joined URL in the same split pane",
                    await showing(reference, "Fixture Two") && store.selectedTab?.id == referencePage?.id
                        && store.secondaryTab?.id == articlePage?.id && store.visibleTabs.count == 2)
                _ = try await addressEditor(expecting: reference)
                let multilineArticle = fixture + "/o\r\nne?\n\nwork\rspace=\u{2028}work"
                guard RuntimeUIRunner.replaceFocusedText(multilineArticle, in: window) else {
                    throw StateError.invalid("Could not enter the multiline address")
                }
                let clickedGo = await RuntimeUIRunner.clickButton("前往", in: window)
                try require(
                    "Clicking Go removes mixed line breaks and opens the other pane's URL in the edited tab",
                    await showing(article, "Fixture One") && clickedGo
                        && store.selectedTab?.id == referencePage?.id
                        && store.secondaryTab?.id == articlePage?.id && store.visibleTabs.count == 2)
                try shortcut("[")
                try require(
                    "Back restores the edited tab's previous URL", await showing(reference, "Fixture Two"))
                _ = try await addressEditor(expecting: reference)
                let changedDraft = RuntimeUIRunner.replaceFocusedText(homePage, in: window)
                try menu(.nextTab)
                try require(
                    "Switching panes dismisses the editor for the previous tab",
                    await showing(article, "Fixture One") && changedDraft
                        && store.secondaryTab?.url == reference)
                try menu(.nextTab)
                try shortcut("w")
                try require(
                    "Closing the active split pane archives it and keeps the other page visible",
                    await showing(article, "Fixture One") && store.state.secondaryTabID == nil
                        && store.state.archive.map(\.tab.url) == [reference] && store.visibleTabs.count == 1)
            }
        case "reopen":
            try require(
                "Relaunch restores the selected Space, Today tab and rendered page",
                await showing(article, "Fixture One") && store.state.currentSpaceID == work.id
                    && store.visibleTabs.count == 1 && store.state.tabs.count == 2)
            try shortcut("y")
            let archive = try await librarySheet()
            try require(
                "The archive offers the closed page for restoration after relaunch",
                await waitFor {
                    store.state.archive.map(\.tab.url) == [reference]
                        && RuntimeUIRunner.control("恢复", role: .button, in: archive) != nil
                })
            try await press("恢复", in: archive)
            try require(
                "Restore in the library reopens the archived page in its Space",
                await showing(reference, "Fixture Two") && store.state.archive.isEmpty
                    && store.selectedTab?.spaceID == work.id)
            try shortcut("w")
            try require(
                "Command-W closes the restored Today tab",
                await waitFor { store.state.archive.map(\.tab.url) == [reference] })
            try shortcut("t", [.command, .shift])
            try require(
                "Command-Shift-T reopens the last closed page",
                await showing(reference, "Fixture Two") && store.state.archive.isEmpty)

            try menu(.history)
            let history = try await librarySheet()
            guard
                await waitFor({
                    history.isKeyWindow && RuntimeUIRunner.firstTextField(in: history.contentView) != nil
                }),
                let search = RuntimeUIRunner.firstTextField(in: history.contentView),
                history.makeFirstResponder(search)
            else { throw StateError.invalid("History search field did not take focus") }
            for (query, expectsResult) in [("missing-workspace-history", false), ("workspace=work", true)] {
                guard search.currentEditor() === history.firstResponder,
                    RuntimeUIRunner.replaceFocusedText(query, in: history)
                else { throw StateError.invalid("History search field did not accept input") }
                try require(
                    expectsResult
                        ? "The matching history entry can be opened" : "History hides unrelated results",
                    await waitFor {
                        let open = RuntimeUIRunner.control("打开", role: .button, in: history)
                        return (open != nil) == expectsResult
                            && (expectsResult || hasText("此 Profile 没有匹配的历史记录。", in: history))
                    })
            }
            try await press("打开", in: history)
            try require(
                "Opening a history result selects its live tab without duplicating it",
                await showing(article, "Fixture One") && store.visibleTabs.count == 2
                    && store.state.tabs.count == 3)
            let liveArticle = store.cachedActiveController
            try await press("切换到 \(home.title)", in: window)
            try require(
                "The first Space restores its original pin and selection",
                await showing(homePage, "Fixture Two") && store.selectedTab?.location == .pinned
                    && store.state.currentSpaceID == home.id && store.visibleTabs.count == 1)
            try await submit(article)
            try require(
                "Re-entering an open URL switches Spaces and reuses the live page",
                await showing(article, "Fixture One") && store.state.currentSpaceID == work.id
                    && store.cachedActiveController === liveArticle && store.state.tabs.count == 3)
        default:
            throw StateError.invalid("Unknown workspace stage: \(stage)")
        }
    }

    private static let browseScenarios = ["command-bar", "reload-and-find", "second-space", "address-editor"]

    static func requestedScenario() -> String? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: "--scenario"), args.indices.contains(index + 1) else {
            return nil
        }
        return args[index + 1]
    }

    private static func inspectElement(in page: WebController, inspector: WebInspector, shortcut: String) async -> Bool {
        guard let window = page.web.window else { return false }
        let point = page.web.convert(NSPoint(x: page.web.bounds.midX, y: page.web.bounds.midY), to: nil)
        guard let down = mouseEvent(.rightMouseDown, at: point, in: window),
            let up = mouseEvent(.rightMouseUp, at: point, in: window)
        else { return false }
        var clicked = false
        let observer = NotificationCenter.default.addObserver(
            forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main
        ) { note in
            guard let menu = note.object as? NSMenu else { return }
            let click: @MainActor () -> Void = {
                let item = menu.items.first { $0.identifier?.rawValue == WebContextMenuChrome.inspectElement }
                clicked = (item?.view as? FeaturedMenuRow)?.shortcut == shortcut && RuntimeUIRunner.clickFeaturedRow(item)
                if !clicked { menu.cancelTrackingWithoutAnimation() }
            }
            RunLoop.main.perform(inModes: [.eventTracking, .common]) {
                MainActor.assumeIsolated(click)
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        guard let content = window.contentView, let hit = content.hitTest(content.convert(point, from: nil))
        else { return false }
        hit.rightMouseDown(with: down)
        hit.rightMouseUp(with: up)
        return await waitFor { clicked && inspector.isVisible }
    }

    private static func observation(expected: String?, observed: String?) -> String? {
        switch (expected, observed) {
        case (let expected?, let observed?): return "expected \(expected); observed \(observed)"
        case (let expected?, nil): return "expected \(expected)"
        case (nil, let observed?): return "observed \(observed)"
        case (nil, nil): return nil
        }
    }
}

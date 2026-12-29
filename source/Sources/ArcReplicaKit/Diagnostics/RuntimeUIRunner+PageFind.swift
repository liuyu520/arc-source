import SwiftUI
import ArcReplicaCore
import WebKit

extension RuntimeUIRunner {
    static func checkPageFind(store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void) async throws {
        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        let address = "http://127.0.0.1:\(port)/curl/page"
        guard let id = store.open(address), let tab = store.tab(id),
            let page = store.controller(tab) as? WebController, let root = window.contentView
        else { throw StateError.invalid("Missing automation fixture tab") }
        page.renderView.frame = NSRect(x: 0, y: 0, width: 420, height: 180)
        root.addSubview(page.renderView)
        defer { page.renderView.removeFromSuperview() }
        guard await IntegrationRunner.waitFor(timeout: .seconds(10), {
            page.websiteAutomationAddress == address && page.web.title == "Automation" && !page.web.isLoading
        }) else { throw StateError.invalid("Loopback automation fixture did not load") }

        let fixture = """
            <p id="pick">Prefix</p>
            <p>The <span>Mi</span><span>XeD</span> token</p>
            <div hidden>hiddenNeedle</div>
            <script>scriptNeedle</script>
            <p>visibleNeedle</p>
            <p>visibleNeedle</p>
            <div style="height:3000px"></div>
            <p id="bottom">bottomNeedle</p>
            """
        let literal = String(decoding: try JSONEncoder().encode(fixture), as: UTF8.self)
        func highlight() async -> String? {
            await invokeWebScript(
                on: page.web, "return [...(CSS.highlights.get('arc-replica-current') || [])][0]?.toString() || ''",
                contentWorld: .defaultClient) as? String
        }
        func scrollY() async throws -> Double {
            (try await page.web.evaluateJavaScript("window.scrollY") as? NSNumber)?.doubleValue ?? -1
        }
        _ = try await page.web.evaluateJavaScript("""
            (function(){
              document.body.innerHTML = \(literal);
              const node = document.getElementById('pick').firstChild;
              const range = document.createRange();
              range.setStart(node, 0);
              range.setEnd(node, 6);
              const selection = window.getSelection();
              selection.removeAllRanges();
              selection.addRange(range);
              window.scrollTo(0, 0);
              return selection.toString();
            })()
            """)
        guard try await page.web.evaluateJavaScript("window.getSelection().toString()") as? String == "Prefix" else {
            throw StateError.invalid("Synthetic selection was not installed")
        }

        guard store.perform(.find) else { throw StateError.invalid("Page find was unavailable") }
        let seeded = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.showFind && store.pageFind.query == "Prefix" && store.pageFind.total == 1 && store.pageFind.index == 1
        }
        let seededSelection = try await page.web.evaluateJavaScript("window.getSelection().toString()") as? String
        check("Find stays on the hidden fixture and adopts the current selection",
            !window.isVisible && !page.web.configuration.websiteDataStore.isPersistent
                && seeded && seededSelection == "Prefix")

        store.pageFind.edit("mixed")
        let mixed = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.pageFind.query == "mixed" && store.pageFind.total == 1 && store.pageFind.index == 1
        }
        let mixedSelection = await highlight()
        check("Mixed-case text split across spans is one match and typing leaves selection mode",
            mixed && mixedSelection == "MiXeD" && !store.pageFind.literal)

        store.pageFind.edit("hiddenNeedle")
        let hidden = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.pageFind.query == "hiddenNeedle" && store.pageFind.message == "无结果" && store.pageFind.index == 0
        }
        store.pageFind.edit("scriptNeedle")
        let scripted = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.pageFind.query == "scriptNeedle" && store.pageFind.message == "无结果" && store.pageFind.index == 0
        }
        check("Hidden and script text are excluded", hidden && scripted)

        store.pageFind.edit("absentNeedle")
        store.pageFind.edit("visibleNeedle")
        let replaced = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.pageFind.query == "visibleNeedle" && store.pageFind.total == 2 && store.pageFind.index == 1
        }
        check("A second term typed inside the scheduled search replaces the first", replaced)

        store.perform(.findNext)
        let forward = await IntegrationRunner.waitFor { store.pageFind.index == 2 && store.pageFind.total == 2 }
        store.perform(.findNext)
        let wrappedForward = await IntegrationRunner.waitFor { store.pageFind.index == 1 }
        store.pageFind.dismiss()
        let closed = await IntegrationRunner.waitFor { !store.showFind }
        store.perform(.findPrevious)
        let wrappedBackward = await IntegrationRunner.waitFor { store.pageFind.index == 2 }
        store.perform(.findNext)
        let wrappedAgain = await IntegrationRunner.waitFor { store.pageFind.index == 1 }
        check("Next and previous wrap in both directions after dismiss",
            forward && wrappedForward && closed && wrappedBackward && wrappedAgain && !store.showFind)

        store.perform(.find)
        store.pageFind.edit("")
        let cleared = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.pageFind.query.isEmpty && store.pageFind.total == 0 && store.pageFind.index == 0
        }
        let noHighlight = await highlight() == ""
        check("Clearing the query removes the active match", cleared && noHighlight)

        store.pageFind.dismiss()
        _ = await IntegrationRunner.waitFor { !store.showFind }
        _ = try await page.web.evaluateJavaScript("window.scrollTo(0,0); window.scrollY")
        let origin = try await scrollY()
        guard store.perform(.find) else { throw StateError.invalid("Page find did not reopen for scroll") }
        store.pageFind.edit("bottomNeedle")
        let hit = await IntegrationRunner.waitFor(timeout: .seconds(2)) {
            store.pageFind.query == "bottomNeedle" && store.pageFind.total == 1 && store.pageFind.index == 1
        }
        let moved = try await scrollY()
        let bottomSelection = await highlight()
        store.perform(.find)
        store.pageFind.dismiss(restore: true)
        let restoredBar = await IntegrationRunner.waitFor { !store.showFind }
        let restored = await IntegrationRunner.waitForDocument("Math.abs(window.scrollY) < 2", in: page.web)
        check("A long page scrolls to the match and dismiss restores the origin",
            hit && bottomSelection == "bottomNeedle" && moved > origin + 400 && restoredBar && restored)
    }

    static func checkFindControls(store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void) async throws {
        guard let page = store.cachedActiveController as? WebController, let root = window.contentView else {
            throw StateError.invalid("Missing find host")
        }
        root.addSubview(page.renderView)
        defer { page.renderView.removeFromSuperview() }
        _ = try await page.web.evaluateJavaScript("getSelection().removeAllRanges(); true")
        let bar = NSHostingView(rootView: FindBar(store: store))
        bar.frame = root.bounds
        let find = store.pageFind
        guard performCommandKey("f") else { throw StateError.invalid("Missing find command") }
        root.addSubview(bar)
        defer { bar.removeFromSuperview() }
        func focused(_ text: String) -> Bool {
            bar.layoutSubtreeIfNeeded()
            guard let editor = window.firstResponder as? NSTextView else { return false }
            return editor.isFieldEditor && editor.string == text && editor.selectedRange().length == text.utf16.count
        }
        let initial = await IntegrationRunner.waitFor { focused("bottomNeedle") }
        let entered = replaceFocusedText("visibleNeedle", in: window)
        let typed = await IntegrationRunner.waitFor { find.total == 2 && find.index == 1 }
        check("The real field searches while typing and reopens with the remembered query", initial && entered && typed)
        let pageFocused = window.makeFirstResponder(page.web)
        let repeated = performCommandKey("f")
        let refocused = await IntegrationRunner.waitFor { focused("visibleNeedle") }
        check("A second Command-F selects the existing query after the page took focus",
            pageFocused && repeated && refocused)
        let next = performCommandKey("g")
        let moved = await IntegrationRunner.waitFor { find.index == 2 }
        let previous = performCommandKey("g", modifiers: [.command, .shift])
        let returned = await IntegrationRunner.waitFor { find.index == 1 }
        check("Both menu shortcuts move through matches", next && moved && previous && returned)
        let deadline = find.lastActivity
        find.collapse()
        let folded = find.collapsed && find.lastActivity == deadline
        _ = performCommandKey("f")
        let expanded = await IntegrationRunner.waitFor { !find.collapsed && focused("visibleNeedle") }
        check("Collapsing keeps the original deadline and Command-F refocuses and renews it",
            folded && expanded && find.lastActivity > deadline)
        if let editor = window.firstResponder as? NSTextView {
            editor.setMarkedText("wen", selectedRange: NSRange(location: 3, length: 0), replacementRange: editor.selectedRange())
            try await Task.sleep(for: .milliseconds(200))
            let composing = editor.hasMarkedText() && find.query == "visibleNeedle"
            editor.insertText("文字", replacementRange: editor.markedRange())
            let committed = await IntegrationRunner.waitFor { find.query == "文字" && find.message == "无结果" }
            check("Marked text leaves the search alone until the input method commits", composing && committed)
        } else {
            check("Find field editor is present for composition", false)
        }
        find.edit("The token")
        let paragraph = await IntegrationRunner.waitFor { find.total == 1 }
        find.edit("\"The token\"")
        let phrase = await IntegrationRunner.waitFor { find.message == "无结果" }
        find.edit("MiXeD | Prefix")
        let either = await IntegrationRunner.waitFor { find.total == 2 && find.result.snippets.count == 2 }
        find.jump(to: 2)
        let jumped = await IntegrationRunner.waitFor { find.index == 2 }
        check("Paragraph, quoted phrase, alternatives and preview navigation agree", paragraph && phrase && either && jumped)
        find.edit("/[a-z]+needle/")
        let regex = await IntegrationRunner.waitFor { find.total == 3 }
        find.edit("/[/")
        let invalid = await IntegrationRunner.waitFor { find.message == "正则无效" }
        check("Regular expressions return matches and invalid input gives feedback", regex && invalid)
        find.edit("visibleNeedle")
        find.move(backward: false)
        let submitted = await IntegrationRunner.waitFor { find.total == 2 && find.index == 1 }
        _ = try await page.web.evaluateJavaScript("document.body.append('visibleNeedle'); true")
        find.move(backward: false)
        let updated = await IntegrationRunner.waitFor { find.total == 3 && find.index == 2 }
        check("Submitting a pending edit searches once and mutations refresh the index", submitted && updated)
        _ = try await page.web.evaluateJavaScript("document.body.append(' repeat '.repeat(103)); true")
        find.edit("repeat")
        let counted = await IntegrationRunner.waitFor { find.total == 103 && find.result.snippets.count == 50 }
        find.previews(startingAt: 100)
        let paged = await IntegrationRunner.waitFor { find.result.offset == 100 && find.result.snippets.count == 3 }
        find.jump(to: 102)
        let later = await IntegrationRunner.waitFor { find.index == 102 }
        check("Long result lists can page without jumping and then navigate to an absolute result",
            counted && paged && later && find.result.markers.count == 103)
        find.dismiss()
        bar.removeFromSuperview()

        let server = GapProbeServer()
        let port = try server.start()
        defer { server.stop() }
        guard let id = store.open("http://127.0.0.1:\(port)/curl/page"), let tab = store.tab(id),
            let other = store.controller(tab) as? WebController else { throw StateError.invalid("Missing second find tab") }
        other.renderView.frame = root.bounds
        root.addSubview(other.renderView)
        defer { other.renderView.removeFromSuperview() }
        guard await IntegrationRunner.waitFor({ other.web.title == "Automation" && !other.web.isLoading }) else {
            throw StateError.invalid("Second find tab did not load")
        }
        _ = try await other.web.evaluateJavaScript("""
            document.body.innerHTML = '<div style="height:3000px"></div>visibleNeedle';
            window.scrollTo(0, 0); true
            """)
        let ids = Set(store.controllers.keys)
        let across = performCommandKey("f", modifiers: [.command, .shift])
        root.addSubview(bar)
        let fresh = find.query.isEmpty
        find.edit("visibleNeedle")
        let found = await IntegrationRunner.waitFor { !find.scanning && find.tabHits.count == 2 }
        let target = find.tabHits.first { $0.id == page.id }
        check("Space search counts loaded tabs without creating sessions",
            across && fresh && found && target?.count == 3 && ids == Set(store.controllers.keys))
        let untouched = await IntegrationRunner.waitForDocument("scrollY === 0", in: other.web)
        check("Counting does not scroll or replace a tab's own query",
            untouched && other.findMemory.query.isEmpty && page.findMemory.query == "repeat")
        let ready = await IntegrationRunner.waitFor {
            bar.layoutSubtreeIfNeeded()
            return (window.firstResponder as? NSTextView)?.isFieldEditor == true
        }
        let editor = window.firstResponder as? NSTextView
        editor?.doCommand(by: #selector(NSResponder.moveUp(_:)))
        let last = find.selectedHitID == find.tabHits.last?.id
        editor?.doCommand(by: #selector(NSResponder.moveDown(_:)))
        let first = find.selectedHitID == find.tabHits.first?.id
        check("Arrow keys wrap in the Space results without switching tabs",
            ready && last && first && store.selectedTab?.id == other.id)
        if find.selectedHitID != target?.id { editor?.doCommand(by: #selector(NSResponder.moveDown(_:))) }
        editor?.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        let selected = await IntegrationRunner.waitFor {
            store.selectedTab?.id == page.id && find.index == 1 && find.total == 3 && !find.acrossTabs
        }
        check("Selecting a result switches to its page and highlights the first match", selected)
        find.dismiss()
        if !selected { store.select(page.id) }
    }
}

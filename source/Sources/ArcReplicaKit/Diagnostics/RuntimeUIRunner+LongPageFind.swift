import SwiftUI
import ArcReplicaCore
import WebKit

extension RuntimeUIRunner {
    static func checkLongPageFind(store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void) async throws {
        guard let page = store.cachedActiveController as? WebController, let root = window.contentView else {
            throw StateError.invalid("Missing long find host")
        }
        page.renderView.frame = NSRect(x: 0, y: 0, width: 620, height: 360)
        root.addSubview(page.renderView)
        defer { page.renderView.removeFromSuperview() }
        _ = try await page.web.evaluateJavaScript("""
            {
              const pre = document.createElement('pre');
              pre.id = 'long';
              pre.textContent = Array.from({length: 5203}, (_, i) => (i + 1) + ' needle').join('\\n');
              document.body.replaceChildren(pre);
              window.scrollTo(0, 0);
            }
            true
            """)
        func highlight(_ name: String, in world: WKContentWorld) async -> String? {
            await invokeWebScript(
                on: page.web,
                "return [...(CSS.highlights.get(name) || [])][0]?.toString() || ''",
                arguments: ["name": name], contentWorld: world) as? String
        }
        guard store.perform(.find) else { throw StateError.invalid("Long page find unavailable") }
        let find = store.pageFind
        find.edit("needle")
        let counted = await IntegrationRunner.waitFor(timeout: .seconds(10)) {
            find.query == "needle" && find.total == 5203 && find.index == 1 && find.result.snippets.count == 50
        }
        let panel = FindBar(store: store)
        let bounds = CGRect(x: 0, y: 0, width: 1240, height: 760)
        let left = CGRect(x: 0, y: 24, width: 620, height: 360)
        let right = CGRect(x: 920, y: 24, width: 320, height: 360)
        let below = CGRect(x: 920, y: 400, width: 320, height: 360)
        check("Find avoids a top-right match only when its pane lies under the bar",
            find.result.matchRect != nil && panel.placement(in: bounds, page: left) == .topTrailing
                && panel.placement(in: bounds, page: right) == .topLeading
                && panel.placement(in: bounds, page: below) == .topTrailing)
        find.jump(to: 5101)
        let jumped = await IntegrationRunner.waitFor { find.index == 5101 }
        let atJump = await invokeWebScript(on: page.web, """
            const r = [...CSS.highlights.get('arc-replica-current')][0];
            return r.startContainer.data.slice(0, r.startOffset).endsWith('5101 ') &&
                r.getBoundingClientRect().top >= 0 && r.getBoundingClientRect().bottom <= innerHeight;
            """, contentWorld: .defaultClient) as? Bool
        let painted = await invokeWebScript(
            on: page.web, "return CSS.highlights.get('arc-replica-find')?.size", contentWorld: .defaultClient) as? Int
        check("A long log paints a bounded set of nearby matches", (1...120).contains(painted ?? 0))
        find.jump(to: 1)
        let atFirst = await IntegrationRunner.waitFor { find.index == 1 }
        find.move(backward: true)
        let wrapped = await IntegrationRunner.waitFor { find.index == 5203 && find.total == 5203 }
        find.previews(startingAt: 5200)
        let paged = await IntegrationRunner.waitFor {
            find.result.offset == 5200 && find.result.snippets.count == 3 && find.result.markers.count == 200
        }
        check("5203 numbered lines count, jump, wrap backward, and page the last three",
            counted && jumped && atJump == true && atFirst && wrapped && paged && !window.isVisible)

        _ = try await page.web.evaluateJavaScript("window.scrollBy(0,-150); true")
        let origin = (try await page.web.evaluateJavaScript("window.scrollY") as? NSNumber)?.doubleValue ?? -1
        let activity = find.lastActivity
        _ = try await page.web.evaluateJavaScript("""
            {
              const node = document.getElementById('long').firstChild;
              const range = document.createRange();
              range.setStart(node, 0);
              range.setEnd(node, 8);
              CSS.highlights.set('site-marker', new Highlight(range));
            }
            true
            """)
        _ = try await page.web.evaluateJavaScript("document.getElementById('long').append('\\n5204 needle'); true")
        let appended = await IntegrationRunner.waitFor {
            store.showFind && find.total == 5204 && find.index == 5203
        }
        let held = await IntegrationRunner.waitForDocument("Math.abs(window.scrollY - \(origin)) < 2", in: page.web)
        _ = try await page.web.evaluateJavaScript("""
            document.getElementById('long').lastChild.remove();
            true
            """)
        let removed = await IntegrationRunner.waitFor {
            store.showFind && find.total == 5203 && find.index == 5203
        }
        let still = await IntegrationRunner.waitForDocument("Math.abs(window.scrollY - \(origin)) < 2", in: page.web)
        check("Live counts follow appended and removed lines without scrolling or extending the deadline",
            appended && held && removed && still && origin > 0 && find.lastActivity == activity)
        _ = try await page.web.evaluateJavaScript("document.body.insertAdjacentHTML('afterbegin', '<p>needle</p>'); true")
        let anchored = await IntegrationRunner.waitFor { find.total == 5204 && find.index == 5204 }
        check("Prepending a match keeps the original text active", anchored)
        find.dismiss()
        _ = try await page.web.evaluateJavaScript("document.body.append('needle'); true")
        let kept = await highlight("site-marker", in: .page)
        let own = await highlight("arc-replica-current", in: .defaultClient)
        check("Closing Find removes browser highlights and preserves the site's highlight",
            !store.showFind && kept == "1 needle" && own == "")
    }

    static func checkFindIdle(store: BrowserStore, window: NSWindow, check: (String, Bool) -> Void) async throws {
        guard let root = window.contentView, let page = store.cachedActiveController as? WebController else {
            throw StateError.invalid("Missing idle find host")
        }
        root.addSubview(page.renderView)
        let bar = NSHostingView(rootView: FindBar(store: store))
        bar.frame = root.bounds
        root.addSubview(bar)
        defer {
            bar.removeFromSuperview()
            page.renderView.removeFromSuperview()
        }
        let find = store.pageFind
        guard performCommandKey("f"), await IntegrationRunner.waitFor({ find.fieldFocused }) else {
            throw StateError.invalid("The idle check could not focus Find")
        }
        let opened = find.lastActivity
        try await Task.sleep(for: .seconds(4))
        guard replaceFocusedText("5101", in: window) else { throw StateError.invalid("The find editor lost focus") }
        let renewed = find.lastActivity
        try await Task.sleep(until: opened + .seconds(181), clock: .continuous)
        check("Editing Find keeps it open past the first three-minute deadline",
            store.showFind && renewed > opened && find.lastActivity == renewed && !window.isVisible)
        let closed = await IntegrationRunner.waitFor(poll: .milliseconds(100), timeout: .seconds(10)) { !store.showFind }
        check("Find closes after 180 real seconds since the last edit",
            closed && ContinuousClock.now >= renewed + .seconds(180) && !window.isVisible)
    }
}

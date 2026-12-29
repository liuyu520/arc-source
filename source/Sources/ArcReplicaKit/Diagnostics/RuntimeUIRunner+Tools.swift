import ArcReplicaCore
import SwiftUI

extension RuntimeUIRunner {
    static func checkTools(
        store: BrowserStore, window: NSWindow, output: URL, record: (ArcVerificationCheck) -> Void
    ) async throws {
        func check(_ name: String, _ passed: Bool) { record(.init(name: name, passed: passed)) }
        guard let root = window.contentView else { throw StateError.invalid("Missing toolbar host") }
        let toolbar = NSHostingView(rootView: BrowserToolbar(store: store))
        toolbar.frame = NSRect(x: 0, y: 0, width: 1120, height: 42)
        root.addSubview(toolbar)
        defer { toolbar.removeFromSuperview() }
        toolbar.layoutSubtreeIfNeeded()
        guard let button: NSButton = firstMatch(in: toolbar, { view in
            guard let button = view as? NSButton, button.accessibilityIdentifier() == InterfaceID.pageMenu else {
                return nil
            }
            return button
        }), let menu = button.menu else { throw StateError.invalid("Missing page menu") }
        // Populate the native menu without ordering a tracking window on screen.
        menu.delegate?.menuNeedsUpdate?(menu)
        let item = menu.items.first { $0.browserCommand == .tools }
        check("Tools is an enabled global chip on the start page and searchable in the palette",
            store.selectedTab == nil && item?.title == "工具" && item?.isEnabled == true
                && item?.representedObject == nil && item?.view is FeaturedMenuRow
                && BrowserCommands.definition(.tools).inPalette)
        guard clickFeaturedRow(item), let tools = store.tools else {
            throw StateError.invalid("The Tools row did not dispatch its command")
        }
        defer { store.tools = nil }
        let space = store.state.currentSpace
        let tab = BrowserTab(spaceID: space.id, profileID: space.profileID, title: "Tools",
            url: "https://tools.example.test/a?q=1#fragment")
        store.change {
            $0.tabs.append(tab)
            $0.select(tab.id)
        }
        menu.delegate?.menuNeedsUpdate?(menu)
        let commands = menu.items.prefix(4).compactMap(\.browserCommand)
        let pageTools = menu.item(withTitle: "页面工具")?.submenu
        check("Tools follows the URL QR shortcut and coexists with page tools on a selected tab",
            commands == BrowserCommands.linkCommands + [.tools]
                && pageTools?.items.contains { $0.browserCommand == .printPage } == true
                && menu.items[3].representedObject == nil && menu.items[3].isEnabled)
        let editor = NSHostingView(rootView: BrowserToolsView(tools: tools).background(.background))
        root.addSubview(editor)
        defer { editor.removeFromSuperview() }
        editor.setFrameSize(editor.fittingSize)
        editor.layoutSubtreeIfNeeded()
        guard let input = firstMatch(in: editor, { $0 as? NSTextView }) else {
            throw StateError.invalid("Missing Tools text input")
        }
        let sample = "测试二维码 + 100%\nHello, Arc!"
        input.insertText(sample, replacementRange: NSRange(location: 0, length: 0))
        func previewImage() -> NSImage? {
            editor.layoutSubtreeIfNeeded()
            return firstMatch(in: editor) { view in
                guard let image = view as? NSImageView, image.accessibilityLabel() == "文本二维码" else { return nil }
                return image.image
            }
        }
        let rendered = await IntegrationRunner.waitFor { previewImage() != nil }
        var qr = ArcVerificationCheck(name: "The native editor renders a scannable multiline UTF-8 QR code",
            passed: rendered && tools.input == sample && previewImage().flatMap { PageQRCode.payload(in: $0) } == sample)
        if let bitmap = editor.bitmapImageRepForCachingDisplay(in: editor.bounds) {
            editor.cacheDisplay(in: editor.bounds, to: bitmap)
            if let png = bitmap.representation(using: .png, properties: [:]) {
                try png.write(to: output.deletingLastPathComponent().appendingPathComponent("qr.png"))
                qr.artifacts = ["qr.png"]
            }
        }
        record(qr)
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        tools.copy(to: board)
        check("The copied QR image decodes to the exact input",
            tools.copied && NSImage(pasteboard: board).flatMap { PageQRCode.payload(in: $0) } == sample)
        tools.input = String(repeating: "中", count: PageQRCode.maximumBytes / 3 + 1)
        check("Oversized input removes the previous QR code and copy action",
            !tools.copied && tools.output.pasteboardItem == nil)
        tools.input = sample
        tools.mode = .encode
        tools.copy(to: board)
        let encoded = board.string(forType: .string)
        check("URL encoding copies a component and keeps the input unchanged",
            tools.input == sample && encoded == TextConversions.encodeURLComponent(sample))
        tools.mode = .decode
        check("Invalid percent escapes suppress copying and reset feedback",
            !tools.copied && tools.output.pasteboardItem == nil)
        tools.input = encoded ?? ""
        tools.copy(to: board)
        check("URL decoding restores the original text", board.string(forType: .string) == sample)
        tools.mode = .unescape
        tools.input = "&lt;b&gt;&#x1F600;&lt;/b&gt; &amp;lt;"
        tools.copy(to: board)
        check("HTML unescape copies literal markup and decodes only one layer",
            board.string(forType: .string) == "<b>😀</b> &lt;")
        tools.mode = .escape
        tools.copy(to: board)
        check("HTML escape operates on the same input",
            board.string(forType: .string) == TextConversions.escapeHTML(tools.input))
        tools.input = ""
        check("Clearing the input clears the preview without presenting a window",
            tools.output.pasteboardItem == nil && !window.isVisible)
        store.tools = nil
        let pageQR = menu.items.first { $0.browserCommand == .pageQR }
        let clicked = clickFeaturedRow(pageQR)
        check("The URL shortcut still takes the selected tab's complete address",
            clicked && store.pageQR?.url == tab.url && store.tools == nil)
        let reopened = clickFeaturedRow(menu.items.first { $0.browserCommand == .tools })
        check("Reopening Tools closes the URL card and creates a fresh draft",
            reopened && store.pageQR == nil && store.tools !== tools && store.tools?.mode == .qr
                && store.tools?.input == "")
    }
}

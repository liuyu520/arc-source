import AppKit
import WebKit

/// Who already owns the key. Type travel used to treat only `NSTextView` and class names
/// containing `WKWeb` as busy. A website field makes `WKContentView` first responder, so
/// the letters never matched and landed in the sidebar capsule instead of the page.
enum KeyboardFocus {
    static func pageOrField(_ responder: NSResponder?) -> Bool {
        var current = responder
        var hops = 0
        while let node = current, hops < 24 {
            hops += 1
            if node is NSText || node is WKWebView { return true }
            if let field = node as? NSTextField, field.isEditable { return true }
            if webContentName(NSStringFromClass(type(of: node))) { return true }
            guard let view = node as? NSView else { return false }
            current = view.superview
        }
        return false
    }

    /// Chrome fields, including the moment before the field editor attaches.
    /// A page content view is not one of these, so extension shortcuts still reach the page.
    static func nativeField(_ responder: NSResponder?) -> Bool {
        var current = responder
        var hops = 0
        while let node = current, hops < 12 {
            hops += 1
            if node is NSText { return true }
            if let field = node as? NSTextField, field.isEditable { return true }
            if node is WKWebView || webContentName(NSStringFromClass(type(of: node))) { return false }
            guard let view = node as? NSView else { return false }
            current = view.superview
        }
        return false
    }

    static func clickTargetsPageOrField(_ event: NSEvent) -> Bool {
        guard let content = event.window?.contentView else { return false }
        let hit = content.hitTest(content.convert(event.locationInWindow, from: nil))
        return pageOrField(hit)
    }

    private static func webContentName(_ name: String) -> Bool {
        name.contains("WKContent") || name.contains("WKWeb") || name.contains("WebHTML")
            || name.contains("WKPDF") || name.contains("WKText")
    }
}

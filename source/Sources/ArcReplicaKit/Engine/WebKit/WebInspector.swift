import AppKit
import WebKit

/// The same inspector that WebKit opens from the page's native context menu.
@MainActor struct WebInspector {
    private let inspector: NSObject

    init?(for web: WKWebView) {
        self.init(owner: web, getter: "_inspector")
    }

    init?(detachedIn window: NSWindow) {
        // A detached inspector's window delegate exposes the inspector for its original page.
        self.init(owner: window.delegate as? NSObject, getter: "inspector")
    }

    private init?(owner: NSObject?, getter: String) {
        guard let owner, owner.responds(to: NSSelectorFromString(getter)),
            let inspector = owner.value(forKey: getter) as? NSObject,
            ["isVisible", "show", "close"].allSatisfy({ inspector.responds(to: NSSelectorFromString($0)) })
        else { return nil }
        self.inspector = inspector
    }

    var isVisible: Bool { inspector.value(forKey: "isVisible") as? Bool == true }

    func toggle() {
        _ = inspector.perform(NSSelectorFromString(isVisible ? "close" : "show"))
    }
}

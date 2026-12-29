import AppKit
import ArcReplicaCore
import WebKit

/// Failure snapshot an agent can read without replaying the runner.
@MainActor enum InterfaceProbe {
    static func snapshot(store: BrowserStore, window: NSWindow) async -> [String: Any] {
        var probe: [String: Any] = [
            "keyWindow": window.isKeyWindow,
            "firstResponder": window.firstResponder.map { String(describing: type(of: $0)) } ?? "nil",
            "fieldEditor": (window.firstResponder as? NSTextView)?.isFieldEditor == true,
            "palette": store.palette.map { String(describing: $0) } ?? "",
            "sheet": window.attachedSheet == nil ? "" : (window.attachedSheet?.title ?? "attached"),
            "message": store.message ?? "",
        ]
        if let tab = store.selectedTab {
            probe["selected"] = ["id": tab.id.uuidString, "url": tab.url, "title": tab.title]
        }
        if let page = store.cachedActiveController as? WebController {
            var info: [String: Any] = [
                "url": page.web.url?.absoluteString ?? "",
                "title": page.web.title ?? "",
                "loading": page.web.isLoading,
            ]
            if let active = try? await page.web.evaluateJavaScript(
                "document.activeElement ? document.activeElement.id : ''") as? String
            {
                info["activeElement"] = active
            }
            probe["page"] = info
        }
        probe["controls"] = listedControls(in: window, limit: 40)
        if let sheet = window.attachedSheet {
            probe["sheetControls"] = listedControls(in: sheet, limit: 20)
        }
        return probe
    }

    private static func listedControls(in element: AnyObject, limit: Int) -> [[String: Any]] {
        var found: [[String: Any]] = []
        func walk(_ node: AnyObject) {
            guard found.count < limit else { return }
            let identifier = node.accessibilityIdentifier?() ?? ""
            let label = node.accessibilityLabel?() ?? ""
            let role = node.accessibilityRole?()?.rawValue ?? ""
            let interesting =
                !identifier.isEmpty || role == NSAccessibility.Role.button.rawValue
                || role == NSAccessibility.Role.textField.rawValue
                || role == NSAccessibility.Role.popUpButton.rawValue
            if interesting && (!identifier.isEmpty || !label.isEmpty) {
                var item: [String: Any] = [
                    "role": role,
                    "enabled": node.isAccessibilityEnabled?() ?? false,
                ]
                if !identifier.isEmpty { item["id"] = identifier }
                if !label.isEmpty { item["label"] = label }
                found.append(item)
            }
            for child in node.accessibilityChildren?() ?? [] {
                walk(child as AnyObject)
            }
        }
        walk(element)
        return found
    }
}

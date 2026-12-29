import AppKit
import SwiftUI

public enum NativeSymbolCatalog {
    public static let aliases: [String: String] = DesignResources.decode(
        "NativeSymbolAliases", subdirectory: "Icons")

    public static func systemName(for name: String) -> String? {
        let symbol = aliases[name] ?? name
        return NSImage(systemSymbolName: symbol, accessibilityDescription: nil) == nil ? nil : symbol
    }

    /// Unknown imported names keep their source data while rendering a usable fallback.
    public static func resolve(_ name: String, fallback: String = "globe") -> String {
        systemName(for: name) ?? systemName(for: fallback) ?? "globe"
    }
}

extension Image {
    public init(symbol: BrowserSymbol) { self.init(systemName: symbol.rawValue) }

    public init(resolvingSymbol name: String, fallback: String = "globe") {
        self.init(systemName: NativeSymbolCatalog.resolve(name, fallback: fallback))
    }
}

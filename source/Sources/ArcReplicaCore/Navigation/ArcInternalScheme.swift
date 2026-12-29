import Foundation

/// Arc's own `arc://` pages have no server behind them. Imported tabs, archive entries and
/// history rows still point at them, so they are mapped to the equivalent in-app destination
/// instead of being turned into a web search once the original application is gone.
public enum ArcInternalScheme {
    /// In-app destination that replaces the remote page.
    public enum Destination: Equatable, Sendable {
        case passwords(query: String?)
        case extensions
        case downloads
        case history
        case archive
        case settings
        case searchEngines
        case shortcuts
        case notes
        case files
        case canvas
        /// An `arc://` address with no dedicated page. It still renders a local page instead of
        /// falling through to a web search, and keeps the original address visible.
        case unmapped(address: String)
    }

    /// Every page this router can render, without a query. Used for cross links on the local page.
    public static let allDestinations: [Destination] = [
        .passwords(query: nil), .extensions, .downloads, .history, .archive, .settings,
        .searchEngines, .shortcuts, .notes, .files, .canvas,
    ]

    public static func isInternal(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "arc"
    }

    public static func destination(for url: URL) -> Destination? {
        guard isInternal(url) else { return nil }
        let path = (url.host ?? "") + url.path
        let page = path.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        switch page {
        case "password-manager", "password-manager/passwords", "passwords", "passwords#passwords":
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "q" }?.value
            let trimmed = query?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return .passwords(query: trimmed.isEmpty ? nil : trimmed)
        case "extensions":
            return .extensions
        case "downloads":
            return .downloads
        case "history":
            return .history
        case "archive":
            return .archive
        case "settings", "preferences":
            return .settings
        case "settings/searchengines", "settings/search":
            return .searchEngines
        case "settings/shortcuts":
            return .shortcuts
        case "notes":
            return .notes
        case "files":
            return .files
        case "canvas", "easel":
            return .canvas
        default:
            // Unknown Arc pages still answer locally: every `arc://` page was served by Arc's own
            // backend, so rewriting it into a web search would land nowhere useful.
            return .unmapped(address: url.absoluteString)
        }
    }

    /// Address shown in the URL field for an internal destination. Navigating it again is a no-op
    /// reload of the same page, so the field keeps a stable value.
    public static func address(for destination: Destination) -> String {
        switch destination {
        case .passwords(let query):
            guard let query, !query.isEmpty else { return "arc://password-manager/passwords" }
            var components = URLComponents()
            components.scheme = "arc"
            components.host = "password-manager"
            components.path = "/passwords"
            components.queryItems = [URLQueryItem(name: "q", value: query)]
            return components.url?.absoluteString ?? "arc://password-manager/passwords"
        case .extensions: return "arc://extensions/"
        case .downloads: return "arc://downloads/"
        case .history: return "arc://history/"
        case .archive: return "arc://archive/"
        case .settings: return "arc://settings/"
        case .searchEngines: return "arc://settings/searchEngines"
        case .shortcuts: return "arc://settings/shortcuts"
        case .notes: return "arc://notes/"
        case .files: return "arc://files/"
        case .canvas: return "arc://canvas/"
        case .unmapped(let address): return address
        }
    }
}

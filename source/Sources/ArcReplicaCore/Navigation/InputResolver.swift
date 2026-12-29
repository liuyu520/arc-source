import Foundation

public enum BrowserInput: Equatable, Sendable {
    case navigation(URL)
    case search(String)
}

public enum InputResolver {
    public static func resolve(_ input: String) -> URL? {
        switch parse(input) {
        case .navigation(let url): return url
        case .search(let query): return defaultSearchURL(query)
        case nil: return nil
        }
    }

    public static func parse(_ input: String) -> BrowserInput? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if text == "about:blank" { return .navigation(URL(string: text)!) }
        let lower = text.lowercased()
        if lower.hasPrefix("https://") || lower.hasPrefix("http://") {
            guard let url = URL(string: text), let host = url.host, !host.isEmpty else { return nil }
            return .navigation(url)
        }
        // Arc's own pages are rendered locally; do not degrade them to a web search.
        if lower.hasPrefix("arc://") {
            guard let url = URL(string: text), ArcInternalScheme.destination(for: url) != nil
            else { return .search(text) }
            return .navigation(url)
        }
        // Deliberately reject executable and internal schemes instead of guessing them as URLs.
        if lower.hasPrefix("file:") {
            guard let url = URL(string: text), url.isFileURL, [nil, "", "localhost"].contains(url.host),
                url.path.hasPrefix("/")
            else { return nil }
            return .navigation(url)
        }
        if lower.hasPrefix("javascript:") || lower.hasPrefix("data:") { return nil }
        if !text.contains(where: { $0.isWhitespace }),
            text.contains(".") || lower.hasPrefix("localhost") || text.hasPrefix("[")
        {
            let scheme =
                (lower.hasPrefix("localhost") || lower.hasPrefix("127.0.0.1") || lower.hasPrefix("[::1]"))
                ? "http://" : "https://"
            if let url = URL(string: scheme + text), url.host != nil { return .navigation(url) }
        }
        return .search(text)
    }

    static func defaultSearchURL(_ query: String) -> URL {
        var components = URLComponents(string: "https://www.google.com/search")!
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        return components.url!
    }
}

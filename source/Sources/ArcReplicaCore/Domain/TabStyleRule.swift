import Foundation

public struct TabStyleRule: Identifiable, Codable, Equatable, Sendable {
    public var id: String { urlPrefix }
    public let urlPrefix: String
    public let backgroundHex: String?
    public let iconPrefix: JSONValue?

    public init?(urlPrefix: String, backgroundHex: String, iconPrefix: JSONValue?) {
        let text = urlPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let parts: URLComponents
        if let explicit = URLComponents(string: text), let scheme = explicit.scheme,
            text.hasPrefix(scheme + "://")
        {
            parts = explicit
        } else if case .navigation(let url) = InputResolver.parse(text),
            let resolved = URLComponents(url: url, resolvingAgainstBaseURL: false)
        {
            parts = resolved
        } else {
            return nil
        }
        guard
            parts.host?.isEmpty == false
                || (parts.scheme?.lowercased() == "file" && parts.path.hasPrefix("/"))
                || text == "about:blank", let prefix = parts.normalizedTabAddress
        else { return nil }
        let color = backgroundHex.trimmingCharacters(in: .whitespacesAndNewlines)
        let hex = SpaceThemeColor.normalizedHex(color)
        guard color.isEmpty || hex != nil, hex != nil || iconPrefix != nil else { return nil }
        self.urlPrefix = prefix
        self.backgroundHex = hex
        self.iconPrefix = iconPrefix
    }

    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let prefix = try fields.decode(String.self, forKey: .urlPrefix)
        let color = try fields.decodeIfPresent(String.self, forKey: .backgroundHex) ?? ""
        let icon = try fields.decodeIfPresent(JSONValue.self, forKey: .iconPrefix)
        guard let rule = Self(urlPrefix: prefix, backgroundHex: color, iconPrefix: icon) else {
            throw DecodingError.dataCorruptedError(
                forKey: .urlPrefix, in: fields, debugDescription: "标签样式需要有效的网址前缀和至少一项样式")
        }
        self = rule
    }
}

extension BrowserState {
    public func tabStyle(for tab: BrowserTab) -> TabStyleRule? {
        guard let rules = tabStyleRules, !rules.isEmpty,
            let key = URLComponents(string: tab.url)?.normalizedTabAddress
        else { return nil }
        return rules.lazy.filter { key.hasPrefix($0.urlPrefix) }
            .max { $0.urlPrefix.utf8.count < $1.urlPrefix.utf8.count }
    }
}

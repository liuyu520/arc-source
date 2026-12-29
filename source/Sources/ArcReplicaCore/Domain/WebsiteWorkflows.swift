import Foundation

public struct WebsiteRuleVersion: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let date: Date
    public let address: String
    public let rule: WebsiteFillRule
}

extension WebsiteFillRule {
    public enum Scope: String, Codable, CaseIterable, Sendable {
        case exact, parameters, path, route, prefix
    }

    public var active: Bool { paused != true && hasEnabledSteps }

    public var templates: [String] {
        steps.compactMap { $0.isEnabled && $0.action == .fill && $0.useVariables == true ? $0.text : nil }
    }

    public var requiresManualRun: Bool {
        templates.contains { WebsiteVariables.requiresInput($0) || WebsiteVariables.requiresClipboard($0) }
    }

    public func title(at key: String) -> String {
        if let name, !name.isEmpty { return name }
        guard let url = URL(string: key) else { return "网站自动化" }
        return (url.displayHost ?? "") + (url.path == "/" ? "" : url.path)
    }

    public static func canIgnore(_ name: String) -> Bool {
        let normalized = name.lowercased().filter { $0.isLetter || $0.isNumber }
        return !normalized.isEmpty && !["tenant", "corp", "org", "account", "workspace", "userid", "team",
            "token", "secret", "session", "auth", "password", "signature"].contains { normalized.contains($0) }
    }

    public func prepared(at address: String) -> Self? {
        guard Self.address(for: URL(string: address)) == address, !steps.isEmpty, steps.count <= 100,
              shortcut.map({ (1...9).contains($0) }) ?? true else { return nil }
        var result = self
        result.steps = steps.compactMap { $0.prepared(for: address) }
        guard result.steps.count == steps.count else { return nil }
        if scope == .parameters || scope == .route {
            let keys = ignoredParameters ?? []
            guard keys.allSatisfy(Self.canIgnore), scope == .route || !keys.isEmpty else { return nil }
        } else { result.ignoredParameters = nil }
        if requiresManualRun { result.onVisit = false }
        return result
    }

    // Only drop explicitly selected names. Keep all remaining encoded pairs, including duplicates, in order.
    private func filtered(_ query: String?) -> String? {
        guard let query else { return nil }
        let ignored = Set((ignoredParameters ?? []).filter(Self.canIgnore))
        let pairs = query.split(separator: "&", omittingEmptySubsequences: false).filter { pair in
            let key = String(pair.prefix { $0 != "=" })
            return !ignored.contains(key.removingPercentEncoding ?? key)
        }
        return pairs.isEmpty ? nil : pairs.joined(separator: "&")
    }

    public func matches(_ address: String, savedAt key: String) -> Bool {
        if key == address { return true }
        guard let scope, scope != .exact,
              let source = URLComponents(string: key), let page = URLComponents(string: address),
              source.scheme == page.scheme, source.percentEncodedHost == page.percentEncodedHost,
              source.port == page.port, page.user == nil, page.password == nil else { return false }
        let path = source.percentEncodedPath
        let samePath = path == page.percentEncodedPath
        let sameFragment = source.percentEncodedFragment == page.percentEncodedFragment
        let sameQuery = source.percentEncodedQuery == page.percentEncodedQuery
        switch scope {
        case .exact: return false
        case .parameters:
            return samePath && sameFragment && filtered(source.percentEncodedQuery) == filtered(page.percentEncodedQuery)
        case .path:
            // Never collapse two hash-router destinations into the same page.
            let routed = [source, page].contains { $0.fragment?.hasPrefix("/") == true || $0.fragment?.hasPrefix("!") == true }
            return samePath && sameQuery && (!routed || sameFragment)
        case .route:
            func route(_ parts: URLComponents) -> [String?] {
                let values = parts.percentEncodedFragment?.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)
                return [values?.first.map(String.init), filtered(values?.dropFirst().first.map(String.init))]
            }
            return samePath && source.fragment != nil && route(source) == route(page)
                && filtered(source.percentEncodedQuery) == filtered(page.percentEncodedQuery)
        case .prefix:
            return sameQuery && sameFragment && (samePath || page.percentEncodedPath.hasPrefix(path.hasSuffix("/") ? path : path + "/"))
        }
    }
}

extension BrowserProfile {
    public func websiteMatches(_ address: String) -> [String] {
        guard let rules = websiteFillRules else { return [] }
        if rules[address] != nil { return [address] }
        return rules.compactMap { key, rule in rule.matches(address, savedAt: key) ? key : nil }.sorted()
    }

    public func websiteRuleKey(_ address: String) -> String? {
        let matches = websiteMatches(address)
        return matches.count == 1 ? matches[0] : nil
    }

    /// All edits use optimistic concurrency, including rename, delete, import and undo.
    @discardableResult public mutating func replaceWebsiteRule(
        at key: String, expected: WebsiteFillRule?, with rule: WebsiteFillRule?, movingTo destination: String? = nil
    ) -> Bool {
        let next = destination ?? key
        var rules = websiteFillRules ?? [:]
        guard rules[key] == expected, next == key || rules[next] == nil else { return false }
        if let rule {
            guard rule.prepared(at: next) == rule else { return false }
            if let slot = rule.shortcut,
               rules.contains(where: { $0.key != key && $0.value.shortcut == slot }) { return false }
        }
        if next == key && expected == rule { return true }
        if let expected, let safe = expected.prepared(at: key) {
            let version = WebsiteRuleVersion(id: UUID(), date: Date(), address: key, rule: safe)
            websiteRuleVersions = [version] + (websiteRuleVersions ?? []).prefix(39)
        }
        rules[key] = nil
        rules[next] = rule
        websiteFillRules = rules
        return true
    }
}

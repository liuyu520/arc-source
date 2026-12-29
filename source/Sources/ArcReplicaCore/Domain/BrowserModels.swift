import Foundation
import Network

public enum TabLocation: String, Codable, CaseIterable, Hashable, Sendable { case favorite, pinned, today }

public enum SidebarIconTarget: Hashable, Sendable {
    case tab(UUID)
    case folder(UUID)
    case space(UUID)
    /// The icon every folder made from now on starts with.
    case folderDefault
}

public enum TabArchiveInterval: String, CaseIterable, Codable, Sendable {
    case twentySeconds, oneHour, sixHours, twelveHours, twentyFourHours, sevenDays, thirtyDays, never

    public var hours: Double {
        switch self {
        case .twentySeconds: 20.0 / 3600
        case .oneHour: 1
        case .sixHours: 6
        case .twelveHours: 12
        case .twentyFourHours: 24
        case .sevenDays: 7 * 24
        case .thirtyDays: 30 * 24
        case .never: 0
        }
    }
}

public struct LoginCookieSite: Codable, Hashable, Sendable {
    public let host: String
    public var includesSubdomains: Bool

    public init?(_ input: String, includesSubdomains: Bool) {
        var host = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if host.hasSuffix(".") { host.removeLast() }
        let labels = host.components(separatedBy: ".")
        guard labels.count >= 2, host.utf8.count <= 253,
            labels.allSatisfy({ label in
                (1...63).contains(label.utf8.count) && label.first != "-" && label.last != "-"
                    && label.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 }
            })
        else { return nil }
        self.host = host
        self.includesSubdomains = includesSubdomains
    }

    public func matches(_ domain: String) -> Bool {
        let name = domain.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return name == host || (includesSubdomains && name.hasSuffix("." + host))
    }
}

/// Space isolation applies to the whole HTTP(S) host, independent of cookie renewal.
public struct SpaceCookieSite: Codable, Equatable, Sendable, Identifiable {
    public let scheme: String
    public let host: String
    public let includesSubdomains: Bool
    public var address: String { "\(scheme)://\(host)" }
    public var id: String { address }
    public var supportsSubdomains: Bool { IPv4Address(host) == nil && !host.contains(":") }

    public init?(_ input: String, includesSubdomains: Bool = false) {
        guard let site = ResidentWebsite.parse(input), !site.host.hasSuffix(".") else { return nil }
        let ipv6 = site.host.hasPrefix("[") && site.host.hasSuffix("]")
            && IPv6Address(String(site.host.dropFirst().dropLast())) != nil
        guard ipv6 || site.host == "localhost"
            || LoginCookieSite(site.host, includesSubdomains: false) != nil else { return nil }
        scheme = site.scheme
        host = site.host
        self.includesSubdomains = includesSubdomains && !ipv6 && IPv4Address(site.host) == nil
    }

    public func matches(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == scheme, let name = ResidentWebsite.websiteHost(url) else {
            return false
        }
        return name == host || (includesSubdomains && name.hasSuffix("." + host))
    }

    static let defaults = [SpaceCookieSite("https://chatgpt.com")].compactMap { $0 }
}

public struct BrowserProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var archiveHoursOverride: Double?
    public var arcProfilePath: String?
    public var searchURLTemplate: String?
    public var preferredLanguages: String?
    public var downloadDirectory: String?
    public var historyLimitOverride: Int?
    /// nil uses the built-in sites; an explicit empty list disables renewal.
    public var loginCookieSites: [LoginCookieSite]?
    /// A missing list uses the built-in sites. Server IPs require an explicit rule.
    /// An empty list disables isolation for this Profile.
    public var spaceCookieSites: [SpaceCookieSite]?
    public var effectiveSpaceCookieSites: [SpaceCookieSite] { spaceCookieSites ?? SpaceCookieSite.defaults }
    /// nil leaves the built-in tracker list off. Each Profile compiles its own rule list.
    public var blocksAdsAndTrackers: Bool?
    /// Keyword site search. nil keeps the Profile search template, which still falls back to Google.
    public var siteSearches: [SiteSearch]?
    /// Ordered website actions per full page address. The saved key also holds legacy single-field rules.
    /// A missing collection predates automation or was never configured. Empty means explicitly cleared.
    public var websiteFillRules: [String: WebsiteFillRule]?
    public var websiteRuleVersions: [WebsiteRuleVersion]?
    public init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

public struct Space: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var profileID: UUID
    public var title: String
    public var icon: String
    public var color: String
    public var arcID: String?
    public var arcTheme: JSONValue?
    public var arcIcon: JSONValue?
    public var pinnedSectionCollapsed: Bool?
    public init(
        id: UUID = UUID(), profileID: UUID, title: String, icon: String = "sparkles", color: String = "D8D1EF"
    ) {
        self.id = id
        self.profileID = profileID
        self.title = title
        self.icon = icon
        self.color = color
    }
}

public struct BrowserTab: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var spaceID: UUID
    public var profileID: UUID
    public var title: String
    public var url: String
    public var displayHost: String? { URL(string: url)?.displayHost }
    public var customTitle: String?
    public var pinnedURL: String?
    public var location: TabLocation
    public var folderID: UUID?
    public var lastUsedAt: Date
    public var suspended: Bool
    public var arcID: String?
    public var sortIndex: Int?
    public var splitGroupID: UUID?
    public var importedAt: Date?
    public var muted: Bool?
    /// A per-tab preference. Sessions written before this option leave it unset.
    public var keepActive: Bool?
    public var isKeptActive: Bool { keepActive == true && !suspended }
    public var tagged: Bool?
    public var isTagged: Bool { tagged == true }
    /// A sidebar mark on a real website. Blank pages and non-web addresses stay unloaded.
    public var loadsWhenTagged: Bool { isTagged && !suspended && Self.isWebsiteAddress(url) }
    public static func isWebsiteAddress(_ text: String) -> Bool {
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https", let host = url.host, !host.isEmpty
        else { return false }
        return true
    }
    /// nil means full volume. A chosen level is finite and stays between 0 and 1.
    public var mediaVolume: Double?
    public var arcIcon: JSONValue?
    /// Computed so an older session without `muted` stays decodable as unmuted.
    public var isMuted: Bool { muted == true }
    mutating func move(to space: Space, folderID: UUID?) {
        spaceID = space.id
        profileID = space.profileID
        splitGroupID = nil
        sortIndex = nil
        self.folderID = folderID
        if folderID != nil {
            location = .pinned
            pinnedURL = pinnedURL ?? url
        }
    }
    func isVisible(in space: Space) -> Bool {
        location == .favorite ? profileID == space.profileID : spaceID == space.id
    }
    public var playbackVolume: Double {
        guard let mediaVolume, mediaVolume.isFinite else { return 1 }
        return min(1, max(0, mediaVolume))
    }
    public init(
        id: UUID = UUID(), spaceID: UUID, profileID: UUID, title: String, url: String,
        location: TabLocation = .today, folderID: UUID? = nil, now: Date = Date()
    ) {
        self.id = id
        self.spaceID = spaceID
        self.profileID = profileID
        self.title = title
        self.url = url
        self.location = location
        self.folderID = folderID
        self.lastUsedAt = now
        self.suspended = false
        self.pinnedURL = location == .today ? nil : url
    }
}

public struct TabFolder: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID = UUID()
    public var spaceID: UUID
    public var title: String
    public var collapsed: Bool = false
    public var parentID: UUID?
    public var sortIndex: Int?
    public var arcID: String?
    public var arcIcon: JSONValue?
    public init(spaceID: UUID, title: String) {
        self.spaceID = spaceID
        self.title = title
    }
}

public struct ArchivedTab: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID = UUID()
    public var tab: BrowserTab
    public var archivedAt: Date
    public var automatic: Bool
    public var fromLittleArc: Bool?
}

public struct HistoryEntry: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID = UUID()
    public var profileID: UUID
    public var url: String
    public var title: String
    public var visitedAt: Date
    public init(id: UUID = UUID(), profileID: UUID, url: String, title: String, visitedAt: Date) {
        self.id = id
        self.profileID = profileID
        self.url = url
        self.title = title
        self.visitedAt = visitedAt
    }
}

public struct Boost: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID = UUID()
    public var host: String
    public var css: String
    public var enabled: Bool
    /// Original Boost icon as imported from `BoostsImageCache`. Optional so records made in the
    /// settings page and older sessions stay valid.
    public var icon: Data?
    /// Optional page script for this host. nil keeps CSS-only boosts from older sessions.
    public var javascript: String?
    public init(host: String, css: String, enabled: Bool = true, icon: Data? = nil, javascript: String? = nil)
    {
        self.host = host.lowercased()
        self.css = css
        self.enabled = enabled
        self.icon = icon
        self.javascript = javascript
    }
}

public struct RoutingRule: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID = UUID()
    public var hostSuffix: String
    public var spaceID: UUID
    /// Optional so sessions saved before Little Arc routing still decode.
    public var opensInLittleArc: Bool?
    public init(hostSuffix: String, spaceID: UUID, opensInLittleArc: Bool? = nil) {
        self.hostSuffix = hostSuffix.lowercased()
        self.spaceID = spaceID
        self.opensInLittleArc = opensInLittleArc
    }
    public func matches(_ host: String) -> Bool {
        let suffix = hostSuffix.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return !suffix.isEmpty && (host.lowercased() == suffix || host.lowercased().hasSuffix("." + suffix))
    }
}

/// One configured origin that is never suspended and never hidden.
/// Port, path, query, and userinfo are not part of the entry. Another scheme,
/// an extra host label, or a lookalike host is a different site.
/// nil on sessions saved before the list existed; an empty list means the user cleared it.
/// An entry with a `prefix` keeps only the addresses of that origin whose path, query,
/// and fragment begin with that text. The rest of the site is left to the clock.
public struct ResidentWebsite: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var scheme: String
    public var host: String
    /// nil keeps the whole origin. Optional so entries saved before prefixes existed still decode.
    public var prefix: String?

    public init(id: UUID = UUID(), scheme: String, host: String, prefix: String? = nil) {
        self.id = id
        self.scheme = scheme
        self.host = host
        self.prefix = prefix
    }

    public var address: String { "\(scheme)://\(host)" }

    /// The origin followed by the text an address has to begin with.
    public var fullAddress: String { address + (prefix ?? "") }

    /// A bare host is https only. `http` has to be written out.
    public static func parse(_ address: String) -> ResidentWebsite? {
        guard var site = parsePrefix(address) else { return nil }
        site.prefix = nil
        return site
    }

    /// A prefix follows `parse`: a missing scheme is https, the other scheme is another
    /// entry, and port and userinfo are left out. The path, query, and fragment stay and
    /// are compared as written. Text that ends at the host keeps the whole origin.
    public static func parsePrefix(_ text: String) -> ResidentWebsite? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let value = trimmed.range(of: "://") == nil ? "https://\(trimmed)" : trimmed
        guard let url = URL(string: value), let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https", let host = websiteHost(url)
        else { return nil }
        let location = websiteLocation(url)
        return ResidentWebsite(scheme: scheme, host: host, prefix: location == "/" ? nil : location)
    }

    /// The path, query, and fragment of an address, beginning with a slash. An empty path
    /// reads as `/`. Port and userinfo are left out, as they are left out of an entry.
    public static func websiteLocation(_ url: URL) -> String {
        let text = url.absoluteString
        guard let separator = text.range(of: "://"),
            let end = text[separator.upperBound...].firstIndex(where: { $0 == "/" || $0 == "?" || $0 == "#" })
        else { return "/" }
        let location = String(text[end...])
        return location.hasPrefix("/") ? location : "/" + location
    }

    public static func websiteHost(_ url: URL) -> String? {
        guard var host = url.host?.lowercased() else { return nil }
        if host.hasSuffix(".") { host.removeLast() }
        return host.isEmpty ? nil : host
    }

    public func matches(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == scheme, let host = Self.websiteHost(url) else { return false }
        // The host comes first, so a lookalike host that merely begins with this text
        // stays out. Only then does the rest of the address have to begin with the prefix.
        guard host == self.host else { return false }
        guard let prefix else { return true }
        return Self.websiteLocation(url).hasPrefix(prefix)
    }
}

extension BrowserState {
    public func keepsResident(_ url: URL) -> Bool {
        residentWebsites?.contains { $0.matches(url) } == true
    }

    public func keepsResident(_ urlString: String) -> Bool {
        guard residentWebsites?.isEmpty == false, let url = URL(string: urlString) else { return false }
        return keepsResident(url)
    }

    /// False when the text is not an http(s) origin. The same origin is not stored twice.
    @discardableResult public mutating func addResidentWebsite(_ address: String) -> Bool {
        guard let site = ResidentWebsite.parse(address) else { return false }
        var sites = residentWebsites ?? []
        if !sites.contains(where: { $0.prefix == nil && $0.scheme == site.scheme && $0.host == site.host }) {
            sites.append(site)
        }
        residentWebsites = sites
        return true
    }

    /// False when the text is not an http(s) address. The same prefix is not stored twice.
    @discardableResult public mutating func addResidentWebsitePrefix(_ text: String) -> Bool {
        guard let site = ResidentWebsite.parsePrefix(text) else { return false }
        var sites = residentWebsites ?? []
        if !sites.contains(where: { $0.scheme == site.scheme && $0.host == site.host && $0.prefix == site.prefix }) {
            sites.append(site)
        }
        residentWebsites = sites
        return true
    }

    public mutating func removeResidentWebsite(_ id: UUID) {
        guard var sites = residentWebsites else { return }
        sites.removeAll { $0.id == id }
        residentWebsites = sites
    }
}

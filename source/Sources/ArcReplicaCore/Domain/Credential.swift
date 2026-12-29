import Foundation
import Network

/// A saved login scoped to an origin and profile. Legacy host-only entries can
/// match subdomains during manual fill.
public struct Credential: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var host: String
    public var username: String
    public var password: String
    public var origin: String?
    public var profileID: UUID?
    public var note: String
    public var createdAt: Date
    public var updatedAt: Date
    public var lastUsedAt: Date?

    public var lastActivity: Date { max(updatedAt, lastUsedAt ?? updatedAt) }

    public init(
        id: UUID = UUID(), host: String, username: String, password: String, note: String = "",
        origin: String? = nil, profileID: UUID? = nil, createdAt: Date = Date(),
        updatedAt: Date? = nil, lastUsedAt: Date? = nil
    ) {
        self.id = id
        self.host = Credential.normalize(host)
        self.username = username
        self.password = password
        self.origin = origin
        self.profileID = profileID
        self.note = note
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.lastUsedAt = lastUsedAt
    }

    public mutating func recordUse(at date: Date) {
        lastUsedAt = max(lastUsedAt ?? date, date)
    }

    public func hasSameEdit(as other: Credential) -> Bool {
        var entry = self
        entry.lastUsedAt = other.lastUsedAt
        return entry == other && username.utf8.elementsEqual(other.username.utf8)
            && password.utf8.elementsEqual(other.password.utf8)
    }

    /// Remote HTTP is allowed for explicit vault actions only.
    public static func loginOrigin(_ url: URL?, allowRemoteHTTP: Bool = false) -> String? {
        guard let site = CredentialSite(url), allowRemoteHTTP || site.allowsAutomaticLogin else { return nil }
        return site.origin
    }

    public func available(at url: URL, in profile: UUID, manual: Bool) -> Bool {
        guard let site = CredentialSite(url) else { return false }
        return available(at: site, in: profile, manual: manual)
    }

    public func available(at site: CredentialSite, in profile: UUID, manual: Bool) -> Bool {
        if profileID == nil && origin == nil {
            return manual && site.allowsAutomaticLogin && matches(pageHost: site.host)
        }
        return profileID == profile && (manual || site.allowsAutomaticLogin) && matches(site: site)
    }

    public func matches(site: CredentialSite) -> Bool {
        guard let origin else { return false }
        // Earlier saves stored the input spelling of IPv6 literals and ports.
        return origin == site.origin || CredentialSite(URL(string: origin))?.origin == site.origin
    }

    /// Lowercase, strip a trailing dot and a leading `www.` so stored entries and
    /// page hosts compare on the same shape.
    public static func normalize(_ host: String) -> String {
        var value = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        while value.hasSuffix(".") { value.removeLast() }
        if value.hasPrefix("www.") { value.removeFirst(4) }
        if value.contains(":"), let ipv6 = CredentialSite.ipv6Host(value) { return ipv6 }
        return value
    }

    /// True when the page belongs to this entry. A saved parent domain covers
    /// its subdomains; a saved subdomain does not cover the parent.
    public func matches(pageHost: String) -> Bool {
        let page = Credential.normalize(pageHost)
        let stored = Credential.normalize(host)
        guard !page.isEmpty, !stored.isEmpty else { return false }
        return page == stored || page.hasSuffix("." + stored)
    }
}

/// The web origin used by the password editor, vault and WebKit.
public struct CredentialSite: Equatable, Sendable {
    public let host: String
    public let origin: String
    public let allowsAutomaticLogin: Bool

    public init?(address: String) {
        let text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        let authority = text.prefix { !"/?#".contains($0) }
        let hasScheme = authority.hasSuffix(":") && text.dropFirst(authority.count).hasPrefix("//")
        self.init(URL(string: hasScheme ? text : "https://" + text))
    }

    public init?(_ url: URL?) {
        guard let url, var parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let scheme = parts.scheme?.lowercased(), scheme == "https" || scheme == "http",
            var host = url.host(percentEncoded: false)?.lowercased(), !host.isEmpty
        else { return nil }
        let port = parts.port
        if parts.rangeOfPort != nil {
            guard let port, (0...65535).contains(port) else { return nil }
        }

        if parts.percentEncodedHost?.hasPrefix("[") == true {
            guard let ipv6 = Self.ipv6Host(host) else { return nil }
            host = ipv6
            parts.host = "[\(host)]"
        } else {
            guard !host.contains(":"), !Credential.normalize(host).isEmpty else { return nil }
            parts.host = host
        }
        parts.scheme = scheme
        parts.user = nil
        parts.password = nil
        parts.path = ""
        parts.query = nil
        parts.fragment = nil
        parts.port = port == (scheme == "https" ? 443 : 80) ? nil : port
        guard let origin = parts.string else { return nil }
        self.host = host
        self.origin = origin
        allowsAutomaticLogin = scheme == "https" || ["127.0.0.1", "::1", "localhost"].contains(host)
    }

    fileprivate static func ipv6Host(_ host: String) -> String? {
        let literal = host.hasPrefix("[") && host.hasSuffix("]") ? String(host.dropFirst().dropLast()) : host
        guard !literal.contains("%"), let address = IPv6Address(literal) else { return nil }
        let formatted = address.debugDescription
        // Network may render an IPv4 suffix in decimal. URL origins use hex groups.
        guard formatted.contains("."), let colon = formatted.lastIndex(of: ":") else { return formatted }
        let bytes = Array(address.rawValue.suffix(4))
        let high = UInt16(bytes[0]) << 8 | UInt16(bytes[1])
        let low = UInt16(bytes[2]) << 8 | UInt16(bytes[3])
        return String(formatted[...colon]) + String(high, radix: 16) + ":" + String(low, radix: 16)
    }
}

public enum PasswordGenerator {
    public static let lowercase = Array("abcdefghijkmnopqrstuvwxyz")
    public static let uppercase = Array("ABCDEFGHJKLMNPQRSTUVWXYZ")
    public static let digits = Array("23456789")
    public static let symbols = Array("!@#$%^&*-_=+")

    /// Random password that always contains one character from each class.
    public static func make(length: Int = 20) -> String {
        let size = max(length, 8)
        let alphabet = lowercase + uppercase + digits + symbols
        var characters = [
            lowercase.randomElement()!, uppercase.randomElement()!,
            digits.randomElement()!, symbols.randomElement()!,
        ]
        while characters.count < size {
            characters.append(alphabet.randomElement()!)
        }
        return String(characters.shuffled())
    }
}

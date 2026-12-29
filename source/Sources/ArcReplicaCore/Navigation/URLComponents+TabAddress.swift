import Foundation
import Network

extension URL {
    /// A compact navigation label includes the explicit port of an IP literal.
    public var displayHost: String? {
        guard let host else { return nil }
        guard port != nil, IPv4Address(host) != nil || IPv6Address(host) != nil else { return host }
        return formatted(.url.scheme(.never).port(.always).path(.never))
    }
}

extension URLComponents {
    /// Keep the path, query and fragment case-sensitive. A root slash also delimits the host.
    var normalizedTabAddress: String? {
        guard let scheme = scheme?.lowercased(), let host = percentEncodedHost else { return string }
        var parts = self
        parts.scheme = scheme
        parts.percentEncodedHost = host.lowercased()
        if (scheme == "https" && port == 443) || (scheme == "http" && port == 80) { parts.port = nil }
        if parts.percentEncodedPath.isEmpty { parts.percentEncodedPath = "/" }
        return parts.string
    }
}

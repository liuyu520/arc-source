import CryptoKit
import Foundation

/// 「设置 → 资源缓存」的一条规则: 资源地址以 `urlPrefix` 开头时, 由应用的静态资源缓存保存并在
/// 有效期内直接提供, 不再重新下载。多条规则命中同一地址时使用最长的前缀。
public struct StaticResourceCacheRule: Identifiable, Codable, Equatable, Sendable {
    public static let defaultMaxAgeDays = 30
    public static let longestMaxAgeDays = 3650

    public var id: String { urlPrefix }
    /// 规范化后的 `scheme://host/path?query`: 协议和主机小写, 不含片段。
    public let urlPrefix: String
    public let maxAgeDays: Int

    public init?(urlPrefix: String, maxAgeDays: Int = StaticResourceCacheRule.defaultMaxAgeDays) {
        let text = urlPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, (1...StaticResourceCacheRule.longestMaxAgeDays).contains(maxAgeDays) else { return nil }
        guard var parts = URLComponents(string: text), let scheme = parts.scheme?.lowercased(),
            scheme == "https" || scheme == "http", let host = parts.host, !host.isEmpty
        else { return nil }
        parts.scheme = scheme
        parts.host = host.lowercased()
        parts.fragment = nil
        // 只比较规范形式; 用户输入里的空格等字符按地址规则转义。
        parts.percentEncodedPath = parts.percentEncodedPath.isEmpty ? "/" : parts.percentEncodedPath
        guard let url = parts.url else { return nil }
        self.urlPrefix = url.absoluteString
        self.maxAgeDays = maxAgeDays
    }

    /// 缓存条目的最长有效期(秒)。
    public var maxAge: TimeInterval { TimeInterval(maxAgeDays) * 86_400 }

    public func matches(_ url: URL) -> Bool { url.absoluteString.hasPrefix(urlPrefix) }

    private enum CodingKeys: String, CodingKey { case urlPrefix, maxAgeDays }

    public init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        let prefix = try fields.decode(String.self, forKey: .urlPrefix)
        // 旧文件没有有效期时使用默认值。
        let days = try fields.decodeIfPresent(Int.self, forKey: .maxAgeDays) ?? StaticResourceCacheRule.defaultMaxAgeDays
        guard let rule = StaticResourceCacheRule(urlPrefix: prefix, maxAgeDays: days) else {
            throw DecodingError.dataCorruptedError(
                forKey: .urlPrefix, in: fields, debugDescription: "无效的静态资源缓存前缀")
        }
        self = rule
    }
}

extension Array where Element == StaticResourceCacheRule {
    /// 命中地址的最长前缀规则。
    public func staticResourceCacheRule(for url: URL) -> StaticResourceCacheRule? {
        let text = url.absoluteString
        var best: StaticResourceCacheRule?
        for rule in self where text.hasPrefix(rule.urlPrefix) && (best == nil || rule.urlPrefix.count > best!.urlPrefix.count) {
            best = rule
        }
        return best
    }
}

public enum StaticResourceCacheKey {
    /// 地址在磁盘上的文件名: 稳定、无路径分隔符。
    public static func fileName(for url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

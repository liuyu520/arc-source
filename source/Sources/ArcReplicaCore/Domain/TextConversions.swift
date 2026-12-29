import Foundation

public enum TextConversions {
    private static let unreserved = CharacterSet(
        charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")

    public static func encodeURLComponent(_ text: String) -> String? {
        text.addingPercentEncoding(withAllowedCharacters: unreserved)
    }

    public static func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }

    public static func unescapeHTML(_ text: String) -> String {
        // Foundation's inline parser knows HTML named and numeric references. Give it
        // only individual entities so literal tags, whitespace and Markdown stay intact.
        var decoded: [String: String] = [:]
        return text.replacing(#/&(?:[A-Za-z][A-Za-z0-9]{1,31}|#[0-9]+|#[xX][0-9a-fA-F]+);/#) { match in
            let entity = String(match.output)
            if let value = decoded[entity] { return value }
            let parsed = try? AttributedString(
                markdown: entity, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))
            let value = parsed.map { String($0.characters) } ?? entity
            decoded[entity] = value
            return value
        }
    }
}

import Foundation

/// Builds `[title](url)` for the "copy link as Markdown" action.
///
/// Titles can contain brackets and parentheses, and URLs can contain parentheses, so both are
/// escaped instead of being copied verbatim. An unrepresentable link is refused rather than
/// silently producing text that renders as the wrong link.
public enum MarkdownLink {
    public static let maximumBytes = 8_192

    /// A title becomes a safe link label by escaping the characters that would end the label
    /// early. Backslashes go first so the escapes themselves are not doubled.
    public static func escapeTitle(_ title: String) -> String {
        title
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "[", with: "\\[")
            .replacingOccurrences(of: "]", with: "\\]")
    }

    /// URLs keep parentheses balanced when escaped, and whitespace is percent-free because the
    /// destination already comes from `BrowserTab.url`. Only `(`/`)` and spaces need protecting.
    public static func escapeURL(_ url: String) -> String {
        url
            .replacingOccurrences(of: " ", with: "%20")
            .replacingOccurrences(of: "(", with: "\\(")
            .replacingOccurrences(of: ")", with: "\\)")
    }

    public static func isRepresentable(title: String, url: String) -> Bool {
        text(title: title, url: url) != nil
    }

    /// `nil` when the pair cannot be expressed as one well-formed inline link.
    public static func text(title: String, url: String) -> String? {
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty, !trimmedURL.contains("\n"), !trimmedURL.contains("\r"),
            !title.contains("\n"), !title.contains("\r")
        else { return nil }
        let label = escapeTitle(title.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !label.isEmpty else { return nil }
        let text = "[\(label)](\(escapeURL(trimmedURL)))"
        guard text.utf8.count <= maximumBytes else { return nil }
        return text
    }
}

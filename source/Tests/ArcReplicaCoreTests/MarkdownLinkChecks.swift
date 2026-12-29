import ArcReplicaCore
import Foundation

func runMarkdownLinkChecks() throws {
    check(
        "A plain link renders as title and URL",
        MarkdownLink.text(title: "Arc", url: "https://arc.net") == "[Arc](https://arc.net)")
    check(
        "A title keeps brackets that would end the label early",
        MarkdownLink.text(title: "Read [this]", url: "https://example.test/")
            == "[Read \\[this\\]](https://example.test/)")
    check(
        "A title backslash is escaped before the brackets",
        MarkdownLink.text(title: "a\\[b]", url: "https://example.test/")
            == "[a\\\\\\[b\\]](https://example.test/)")
    check(
        "Balanced parentheses in a URL stay inside the destination",
        MarkdownLink.text(title: "Wiki", url: "https://example.test/A_(b)")
            == "[Wiki](https://example.test/A_\\(b\\))")
    check(
        "Spaces in a URL are percent encoded",
        MarkdownLink.text(title: "Search", url: "https://example.test/a b")
            == "[Search](https://example.test/a%20b)")
    check(
        "A title with newlines is refused rather than flattened",
        MarkdownLink.text(title: "two\nlines", url: "https://example.test/") == nil)
    check(
        "An empty title is refused",
        MarkdownLink.text(title: "   ", url: "https://example.test/") == nil)
    check("An empty URL is refused", MarkdownLink.text(title: "Arc", url: " ") == nil)
    check(
        "isRepresentable agrees with text",
        MarkdownLink.isRepresentable(title: "Arc", url: "https://arc.net")
            && !MarkdownLink.isRepresentable(title: "", url: "https://arc.net"))
    let long = String(repeating: "a", count: MarkdownLink.maximumBytes)
    check(
        "An oversized link is refused",
        MarkdownLink.text(title: long, url: "https://example.test/") == nil)
    check(
        "A link just under the ceiling still renders",
        MarkdownLink.text(title: String(repeating: "a", count: 100), url: "https://example.test/") != nil)
}

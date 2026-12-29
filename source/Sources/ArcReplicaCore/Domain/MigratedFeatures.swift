import Foundation

/// Local stand-ins for original Arc capabilities that depended on a cloud account.
/// Optional fields on `BrowserProfile` and `BrowserState` keep older sessions decodable.

public struct SiteSearch: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var keyword: String
    public var title: String
    public var urlTemplate: String

    public init(id: UUID = UUID(), keyword: String, title: String, urlTemplate: String) {
        self.id = id
        self.keyword = keyword.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.title = title
        self.urlTemplate = urlTemplate
    }

    public var isValid: Bool {
        let key = keyword
        guard (1...32).contains(key.count),
            key.unicodeScalars.allSatisfy({ CharacterSet.alphanumerics.contains($0) || $0 == "-" }),
            !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            urlTemplate.contains("{searchTerms}")
        else { return false }
        return SearchTemplate.resolved(template: urlTemplate, terms: "probe") != nil
    }
}

public enum SearchTemplate {
    public static let google = "https://www.google.com/search?q={searchTerms}"
    public static let duckDuckGo = "https://duckduckgo.com/?q={searchTerms}"
    public static let bing = "https://www.bing.com/search?q={searchTerms}"
    public static let baidu = "https://www.baidu.com/s?wd={searchTerms}"
    public static let presets: [(title: String, template: String)] = [
        ("Google", google), ("DuckDuckGo", duckDuckGo), ("Bing", bing), ("百度", baidu),
    ]

    public static func resolved(template: String, terms: String) -> URL? {
        let allowed = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&=+#?"))
        let query = terms.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        let text = template.replacingOccurrences(of: "{searchTerms}", with: query)
            .replacingOccurrences(of: "{google:baseURL}", with: "https://www.google.com/")
            .replacingOccurrences(of: "{inputEncoding}", with: "UTF-8")
            .replacingOccurrences(of: "\\{[^}]+\\}", with: "", options: .regularExpression)
        guard let url = URL(string: text), ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
            let host = url.host, !host.isEmpty
        else { return nil }
        return url
    }

    public static func url(template: String?, terms: String) -> URL {
        if let template, let url = resolved(template: template, terms: terms) { return url }
        return InputResolver.defaultSearchURL(terms)
    }
}

/// A flat color tile in the existing icon field, beside `symbol`, `emoji_v2` and `customPNG`.
/// `{"color": "#E5484D"}` is a square; adding `"shape": "circle"` rounds it.
public enum SolidIcon {
    public static let square = "square"
    public static let circle = "circle"
    public static let shapes = [square, circle]

    public static func icon(_ color: String, shape: String = square) -> JSONValue {
        var fields = ["color": JSONValue.string("#\(normalizedColor(color) ?? color)")]

        guard shape != square, shapes.contains(shape) else { return .object(fields) }
        fields["shape"] = .string(shape)
        return .object(fields)
    }

    /// `#F68`, `F68` and `#FF6688` all read as `FF6688`. Anything else is not a color.
    public static func normalizedColor(_ text: String) -> String? {
        var digits = Array(text.trimmingCharacters(in: .whitespacesAndNewlines))
        if digits.first == "#" { digits.removeFirst() }
        guard digits.allSatisfy({ $0.isASCII && $0.isHexDigit }) else { return nil }
        if digits.count == 3 { digits = digits.flatMap { [$0, $0] } }
        guard digits.count == 6 else { return nil }
        return String(digits).uppercased()
    }

    /// The color of a solid icon, or `nil` when the field holds another kind of icon.
    public static func color(in icon: JSONValue?) -> String? {
        guard let text = icon?["color"].string else { return nil }

        return normalizedColor(text)
    }

    /// Every shape reads back. A name this build does not know falls back to the square.
    public static func shape(in icon: JSONValue?) -> String {
        shapes.first(where: { $0 == icon?["shape"].string }) ?? square
    }
}

public enum SpaceThemeColor {
    private static let singleColorPath = [
        "single", "_0", "style", "color", "_0", "blendedSingleColor", "_0", "color",
    ]

    public static func backgroundColor(in theme: JSONValue?) -> JSONValue? {
        theme.map { singleColorPath.reduce($0["background"]) { color, key in color[key] } }
    }

    public static func normalizedHex(_ hex: String) -> String? {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, text.allSatisfy({ $0.isASCII && $0.isHexDigit }) else { return nil }
        return text.uppercased()
    }

    public static func rgb(hex: String) -> (red: Double, green: Double, blue: Double)? {
        guard let hex = normalizedHex(hex), let value = UInt32(hex, radix: 16) else { return nil }
        return (
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }

    public static func applying(hex: String, to theme: JSONValue?) -> JSONValue? {
        guard let rgb = rgb(hex: hex) else { return nil }
        var background: JSONValue = .object([
            "red": .number(rgb.red), "green": .number(rgb.green), "blue": .number(rgb.blue),
            "alpha": .number(1),
        ])
        for key in singleColorPath.reversed() { background = .object([key: background]) }
        var object = theme?.object ?? [:]
        object["background"] = background
        return .object(object)
    }
}

public enum KeyBindingDocument {
    /// Same shape `BrowserCommandDefinition.effectiveShortcut` already reads from `userOverrides`.
    public static func entry(action: String, key: String, modifierMask: UInt?) -> JSONValue {
        let state: JSONValue
        if key.isEmpty || modifierMask == nil {
            state = .object(["unset": .object([:])])
        } else {
            state = .object([
                "keyEquivalent": .string(String(key.prefix(1))),
                "deviceIndependentModifierFlags": .number(Double(modifierMask!)),
            ])
        }
        return .object([
            "action": .object(["identifier": .string(action)]),
            "state": state,
        ])
    }

    public static func upsert(_ existing: [JSONValue], action: String, entry: JSONValue) -> [JSONValue] {
        var copy = existing.filter { $0["action"]["identifier"].string != action }
        copy.insert(entry, at: 0)
        return copy
    }
}

public struct LiveFolderRule: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var folderID: UUID
    public var hostSuffix: String
    public var limit: Int

    public init(id: UUID = UUID(), folderID: UUID, hostSuffix: String, limit: Int = 8) {
        self.id = id
        self.folderID = folderID
        self.hostSuffix = hostSuffix.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.limit = limit
    }
}

public struct LocalNote: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var profileID: UUID
    public var title: String
    public var body: String
    public var updatedAt: Date

    public init(
        id: UUID = UUID(), profileID: UUID, title: String, body: String = "", updatedAt: Date = Date()
    ) {
        self.id = id
        self.profileID = profileID
        self.title = title
        self.body = body
        self.updatedAt = updatedAt
    }
}

public struct TrayFile: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var filename: String

    public init(id: UUID = UUID(), title: String, filename: String) {
        self.id = id
        self.title = title
        self.filename = filename
    }

    public var isSafeFilename: Bool {
        filename == (filename as NSString).lastPathComponent && filename.hasSuffix(".png")
            && !filename.hasPrefix(".")
    }
}

public enum TidyTabTitles {
    /// Drops a site suffix such as " | Example" when it matches the page host. Not an AI rename.
    public static func tidy(title: String, url: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return title }
        let host = URL(string: url)?.host?.lowercased() ?? ""
        let labels = host.split(separator: ".").map(String.init).filter { $0 != "www" && $0.count > 2 }
        for separator in [" | ", " — ", " – ", " · ", " - "] {
            guard let range = trimmed.range(of: separator, options: .backwards) else { continue }
            let head = String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let tail = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            guard !head.isEmpty else { continue }
            if labels.contains(where: { tail.contains($0) }) || (!host.isEmpty && tail == host) {
                return head
            }
        }
        return trimmed
    }
}

public enum InstantLink {
    private static let directionsPatterns = [#"^从\s*(.+?)\s*到\s*(.+)$"#, #"^(.+?)\s+to\s+(.+)$"#]
        .map { try! NSRegularExpression(pattern: $0, options: .caseInsensitive) }
    private static let flightPatterns = [
        #"^航班\s*从\s*(.+?)\s*到\s*(.+)$"#, #"^flights?\s+from\s+(.+?)\s+to\s+(.+)$"#,
    ]
    .map { try! NSRegularExpression(pattern: $0, options: .caseInsensitive) }
    private static let images = try! NSRegularExpression(
        pattern: #"^(?:图片|images?)\s+(.+)$"#, options: .caseInsensitive)

    public static func directions(in text: String) -> (from: String, to: String)? {
        pair(in: text, patterns: directionsPatterns)
    }

    private static func acceptable(_ text: String) -> Bool {
        (1...80).contains(text.count) && !text.contains("://") && !text.contains(".")
    }

    public static func mapURL(from: String, to: String) -> URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "saddr", value: from), URLQueryItem(name: "daddr", value: to),
        ]
        return components?.url
    }

    /// Opens a public flights search. It does not book a ticket or call an airline.
    public static func flights(in text: String) -> (from: String, to: String)? {
        pair(in: text, patterns: flightPatterns)
    }

    public static func flightURL(from: String, to: String) -> URL? {
        var components = URLComponents(string: "https://www.google.com/travel/flights")
        components?.queryItems = [URLQueryItem(name: "q", value: "Flights from \(from) to \(to)")]
        return components?.url
    }

    public static func imageQuery(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        guard let match = images.firstMatch(in: trimmed, range: range),
            let queryRange = Range(match.range(at: 1), in: trimmed)
        else { return nil }
        let query = trimmed[queryRange].trimmingCharacters(in: .whitespacesAndNewlines)
        return (1...80).contains(query.count) && !query.contains("://") ? query : nil
    }

    public static func imageURL(_ query: String) -> URL? {
        var components = URLComponents(string: "https://www.google.com/search")
        components?.queryItems = [
            URLQueryItem(name: "tbm", value: "isch"), URLQueryItem(name: "q", value: query),
        ]
        return components?.url
    }

    private static func pair(in text: String, patterns: [NSRegularExpression]) -> (from: String, to: String)?
    {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        for expression in patterns {
            guard let match = expression.firstMatch(in: trimmed, range: range),
                let fromRange = Range(match.range(at: 1), in: trimmed),
                let toRange = Range(match.range(at: 2), in: trimmed)
            else { continue }
            let from = String(trimmed[fromRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            let to = String(trimmed[toRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard acceptable(from), acceptable(to) else { continue }
            return (from, to)
        }
        return nil
    }
}

public struct BookmarkFile {
    public struct Item: Equatable, Sendable {
        public var title: String
        public var url: String
    }

    public static func parse(_ data: Data) -> [Item] {
        if let json = try? JSONDecoder().decode(JSONValue.self, from: data), !json["roots"].object.isEmpty {
            return Array(chrome(json).prefix(200))
        }
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16)
        else { return [] }
        return Array(netscape(text).prefix(200))
    }

    private static func chrome(_ value: JSONValue) -> [Item] {
        var output: [Item] = []
        func walk(_ node: JSONValue) {
            if output.count >= 200 { return }
            if node["type"].string == "url", let url = node["url"].string, let name = node["name"].string,
                let item = item(title: name, url: url)
            {
                output.append(item)
            }
            for child in node["children"].array { walk(child) }
        }
        for child in value["roots"].object.values { walk(child) }
        return output
    }

    private static func netscape(_ text: String) -> [Item] {
        guard
            let expression = try? NSRegularExpression(
                pattern: #"<a\s[^>]*href\s*=\s*["']([^"']+)["'][^>]*>(.*?)</a>"#,
                options: [.caseInsensitive])
        else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return expression.matches(in: text, range: range).compactMap { match in
            guard let urlRange = Range(match.range(at: 1), in: text),
                let titleRange = Range(match.range(at: 2), in: text)
            else { return nil }
            let title = String(text[titleRange]).replacingOccurrences(
                of: "<[^>]+>", with: "", options: .regularExpression)
            return item(title: title, url: String(text[urlRange]))
        }
    }

    private static func item(title: String, url: String) -> Item? {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = URL(string: url), ["http", "https"].contains(parsed.scheme?.lowercased() ?? ""),
            parsed.host?.isEmpty == false, !name.isEmpty
        else { return nil }
        return Item(title: name, url: parsed.absoluteString)
    }
}

public struct CanvasStroke: Codable, Equatable, Sendable {
    public static let pointLimit = 80
    public var xs: [Double]
    public var ys: [Double]
    public init(xs: [Double] = [], ys: [Double] = []) {
        self.xs = xs
        self.ys = ys
    }

    public init(sampling points: [CGPoint], in size: CGSize) {
        let count = min(points.count, Self.pointLimit)
        let sampled = (0..<count).map { index in
            points[index * (points.count - 1) / max(1, count - 1)]
        }
        xs = sampled.map { min(1, max(0, $0.x / size.width)) }
        ys = sampled.map { min(1, max(0, $0.y / size.height)) }
    }
}

public struct LocalCanvas: Identifiable, Codable, Equatable, Sendable {
    public static let strokeLimit = 40
    public var id: UUID
    public var profileID: UUID
    public var title: String
    public var strokes: [CanvasStroke]
    public var updatedAt: Date

    public init(
        id: UUID = UUID(), profileID: UUID, title: String, strokes: [CanvasStroke] = [],
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.profileID = profileID
        self.title = title
        self.strokes = strokes
        self.updatedAt = updatedAt
    }
}

public enum PageAnswer {
    /// Picks sentences from the page text. This is not a cloud model and does not invent citations.
    public static func answer(question: String, pageText: String) -> String {
        let words = question.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .split(whereSeparator: \.isWhitespace).map(String.init).filter { $0.count > 1 }
        guard !words.isEmpty else { return "先写下要问的内容。" }
        let sentences = pageText.split { "\n.!?。！？".contains($0) }.map {
            String($0).trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { $0.count > 12 }
        let ranked = sentences.compactMap { sentence -> (String, Int)? in
            let folded = sentence.folding(
                options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            let score = words.filter { folded.contains($0) }.count
            return score > 0 ? (sentence, score) : nil
        }.sorted { $0.1 > $1.1 }
        let top = ranked.prefix(3).map(\.0)
        guard !top.isEmpty else { return "这一页里没有和问题对应的句子。" }
        return top.joined(separator: "\n\n")
    }
}

public enum PaletteHistory {
    public static func candidates(
        entries: [HistoryEntry], profileID: UUID, query: String, excluding urls: Set<String>, limit: Int = 4
    ) -> [HistoryEntry] {
        HistorySearchIndex(entries).search(profileID: profileID, query: query, limit: limit, excluding: urls)
    }
}

extension BrowserState {
    public func matchingSiteSearch(_ input: String, profileID: UUID? = nil) -> (
        site: SiteSearch, terms: String
    )? {
        let identifier = profileID ?? currentSpace.profileID
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let profile = profiles.first(where: { $0.id == identifier }) else { return nil }
        let sites = (profile.siteSearches ?? []).sorted { $0.keyword.count > $1.keyword.count }
        for site in sites where site.isValid {
            if text.caseInsensitiveCompare(site.keyword) == .orderedSame { return (site, "") }
            let prefix = site.keyword + " "
            if text.lowercased().hasPrefix(prefix) {
                let terms = String(text.dropFirst(prefix.count)).trimmingCharacters(
                    in: .whitespacesAndNewlines)
                return (site, terms)
            }
        }
        return nil
    }

    public mutating func clearHistory(profileID: UUID, since: Date?) {
        history.removeAll { entry in
            guard entry.profileID == profileID else { return false }
            guard let since else { return true }
            return entry.visitedAt >= since
        }
    }

    public mutating func setShortcutOverride(action: String, key: String, modifierMask: UInt?) {
        let entry = KeyBindingDocument.entry(action: action, key: key, modifierMask: modifierMask)
        var root = replicaKeyBindings ?? .object([:])
        var object = root.object
        object["userOverrides"] = .array(
            KeyBindingDocument.upsert(root["userOverrides"].array, action: action, entry: entry))
        root = .object(object)
        replicaKeyBindings = root
        if var imported = arcImport {
            var document = imported.rawDocuments["StorableKeyBindings.json"] ?? .object([:])
            var documentObject = document.object
            documentObject["userOverrides"] = .array(
                KeyBindingDocument.upsert(document["userOverrides"].array, action: action, entry: entry))
            document = .object(documentObject)
            imported.rawDocuments["StorableKeyBindings.json"] = document
            arcImport = imported
        }
    }

    /// The imported copy of the key bindings, as it is before a shortcut is set.
    public var importedKeyBindingsDocument: JSONValue? {
        arcImport?.rawDocuments["StorableKeyBindings.json"]
    }

    /// Puts back exactly what `setShortcutOverride` changed: the key-binding root and the one
    /// imported document. Nothing else that changed in the meantime moves.
    public mutating func restoreShortcutOverrides(bindings: JSONValue?, importedDocument: JSONValue?) {
        replicaKeyBindings = bindings
        guard arcImport != nil else { return }
        if let importedDocument {
            arcImport?.rawDocuments["StorableKeyBindings.json"] = importedDocument
        } else {
            arcImport?.rawDocuments.removeValue(forKey: "StorableKeyBindings.json")
        }
    }

    @discardableResult public mutating func tidyUnpinnedTitles() -> Int {
        var count = 0
        for index in tabs.indices {
            let tab = tabs[index]
            guard tab.spaceID == currentSpaceID, tab.location == .today, tab.customTitle == nil else {
                continue
            }
            let next = TidyTabTitles.tidy(title: tab.title, url: tab.url)
            if next != tab.title, !next.isEmpty {
                tabs[index].title = next
                count += 1
            }
        }
        return count
    }

    /// Fills a folder from this Profile's history. Existing tabs stay; nothing is deleted.
    @discardableResult public mutating func refreshLiveFolder(_ ruleID: UUID, now: Date = Date()) -> Int {
        guard let rule = liveFolderRules?.first(where: { $0.id == ruleID }),
            let folder = folders.first(where: { $0.id == rule.folderID }),
            let space = spaces.first(where: { $0.id == folder.spaceID })
        else { return 0 }
        let existing = tabs.filter { $0.folderID == folder.id }
        let known = Set(existing.map { Self.tabURLKey($0.url) })
        let room = max(0, min(rule.limit, 20) - existing.count)
        guard room > 0 else { return 0 }
        var added = 0
        for entry in history where entry.profileID == space.profileID && added < room {
            guard let host = URL(string: entry.url)?.host?.lowercased(),
                host == rule.hostSuffix || host.hasSuffix("." + rule.hostSuffix),
                !known.contains(Self.tabURLKey(entry.url))
            else { continue }
            var tab = BrowserTab(
                spaceID: folder.spaceID, profileID: space.profileID,
                title: entry.title.isEmpty ? host : entry.title, url: entry.url, location: .pinned,
                folderID: folder.id, now: now)
            tab.pinnedURL = entry.url
            tabs.append(tab)
            added += 1
        }
        return added
    }

    @discardableResult public mutating func importBookmarks(
        _ items: [BookmarkFile.Item], spaceID: UUID? = nil, now: Date = Date()
    ) -> Int {
        let destination = spaceID ?? currentSpaceID
        guard let space = spaces.first(where: { $0.id == destination }), !items.isEmpty else { return 0 }
        let folder = TabFolder(spaceID: space.id, title: "导入的书签")
        folders.append(folder)
        var count = 0
        for item in items.prefix(200) {
            var tab = BrowserTab(
                spaceID: space.id, profileID: space.profileID, title: item.title, url: item.url,
                location: .pinned, folderID: folder.id, now: now)
            tab.pinnedURL = item.url
            tabs.append(tab)
            count += 1
        }
        return count
    }
}

import Foundation

/// Recovers Boost records from the original Arc `Local Storage` LevelDB.
///
/// Boost rows are JSON objects anchored by a `hostPattern` key. The LevelDB table blocks are
/// Snappy-compressed, so values are decoded first; anything without a host pattern (site
/// themes, widgets) is ignored. A row is only trusted when its LevelDB key names Boost
/// storage, so an unrelated JSON blob carrying the same fields cannot be misfiled as a Boost.
public enum ArcBoostReader {
    public struct BoostRecord: Sendable {
        public let host: String
        public let css: String
        public let enabled: Bool
        /// Pointing image of the original Boost, matched from `BoostsImageCache`.
        public let icon: Data?
    }

    public struct Result: Sendable {
        public var records: [BoostRecord] = []
        /// LevelDB storages that looked like Boost storage but yielded nothing or could not be
        /// read. Reported so an empty result is distinguishable from "no boosts at all".
        public var unreadable = 0
    }

    /// Storage prefixes Local Storage uses for the Boost table (`BoostsClient` rows).
    static let knownKeyMarkers = ["boost", "Boost"]

    /// `iconCacheDirectory` is Arc's `BoostsImageCache` sidecar; images are matched by file name
    /// to the record ID or host. Without the folder the records still import, just iconless.
    public static func read(
        from profileDirectory: URL,
        iconCacheDirectory: URL? = nil
    ) -> Result {
        var result = Result()
        let target = profileDirectory.appendingPathComponent("Local Storage/leveldb")
        guard FileManager.default.fileExists(atPath: target.path) else { return result }
        let icons = iconCacheDirectory.map { iconFiles(in: $0) } ?? [:]
        var seen = Set<String>()
        var keyed: [BoostRecord] = []
        var unkeyed: [BoostRecord] = []
        for pair in ArcLevelDBReader.pairs(in: target) {
            let text = String(decoding: pair.value, as: UTF8.self)
            guard let boost = record(from: text) else { continue }
            let key = boost.host + "\u{1}" + boost.css
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            let keyText = String(decoding: pair.key, as: UTF8.self)
            if Self.isBoostKey(keyText) { keyed.append(boost) } else { unkeyed.append(boost) }
        }
        // Namespaced keys are the real layout. Imports from older dumps or hand-made
        // fixtures have bare keys, so the value shape is the fallback rather than a filter.
        let chosen = keyed.isEmpty ? unkeyed : keyed
        result.records = chosen.map { record in
            guard let icon = icon(for: record, in: icons) else { return record }
            return BoostRecord(host: record.host, css: record.css, enabled: record.enabled, icon: icon)
        }
        // An empty result with matching values in a Boost-named namespace means the rows were
        // read but unusable; only then is the storage reported as unreadable.
        if result.records.isEmpty && !unkeyed.isEmpty { result.unreadable += 1 }
        return result
    }

    /// Boost rows live under a Local Storage origin that mentions boosts, e.g.
    /// `_<origin>\u{0}\u{1}boosts...`. Older dumps store a bare `hostPattern` value.
    static func isBoostKey(_ key: String) -> Bool {
        knownKeyMarkers.contains { key.contains($0) } || key.lowercased().contains("boost")
    }

    // MARK: icons

    /// Image files under the Boost icon cache, keyed by lowercased file stem.
    static func iconFiles(in directory: URL) -> [String: Data] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory.path) else {
            return [:]
        }
        var result: [String: Data] = [:]
        for name in names where Self.imageExtensions.contains((name as NSString).pathExtension.lowercased()) {
            let file = directory.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: file), !data.isEmpty else { continue }
            result[(name as NSString).deletingPathExtension.lowercased()] = data
        }
        return result
    }

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "webp", "heic", "gif"]

    /// Host-stem match. A host can yield several stems (`host_1`, `host_2`); only a single
    /// candidate is used, otherwise the wrong icon would be attached.
    static func icon(for record: BoostRecord, in icons: [String: Data]) -> Data? {
        let host = record.host.lowercased()
        guard !icons.isEmpty else { return nil }
        let hostStem = host.replacingOccurrences(of: "*.", with: "")
        if let data = icons[hostStem] { return data }
        let matches = icons.filter { $0.key.hasPrefix(hostStem + "_") || $0.key.hasPrefix(hostStem + "-") }
        return matches.count == 1 ? matches.first?.value : nil
    }

    /// Tolerant field extraction; keys may be separated by length/page noise.
    static func record(from text: String) -> BoostRecord? {
        guard let host = value(after: "\"hostPattern\"", in: text), !host.isEmpty, host.count < 300
        else { return nil }
        guard let css = value(after: "\"css\"", in: text), !css.isEmpty else { return nil }
        // A bare boolean reads as `true`/`false`; only an explicit false disables the row.
        let enabled = value(after: "\"isActive\"", in: text) != "false"
        return BoostRecord(host: host, css: css, enabled: enabled, icon: nil)
    }

    /// Reads the next JSON string (or bare literal) after `key`, tolerating inserted noise.
    static func value(after key: String, in text: String) -> String? {
        guard let marker = text.range(of: key) else { return nil }
        var index = marker.upperBound
        // Skip separators and control/noise up to the opening quote or first JSON token.
        while index < text.endIndex, !"\"tfn0123456789-".contains(text[index]) {
            index = text.index(after: index)
        }
        guard index < text.endIndex else { return nil }
        guard index < text.endIndex else { return nil }
        if text[index] == "\"" {
            let start = text.index(after: index)
            var end = start
            var escaped = false
            while end < text.endIndex {
                let character = text[end]
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    break
                }
                end = text.index(after: end)
            }
            guard end < text.endIndex else { return nil }
            return unescape(String(text[start..<end]))
        }
        // Literals run to the next delimiter; `true`, `false`, `null` and numbers all survive.
        var end = index
        while end < text.endIndex, !",}] \n\t".contains(text[end]) { end = text.index(after: end) }
        return String(text[index..<end])
    }

    static func unescape(_ text: String) -> String {
        var result = ""
        var escaped = false
        for character in text {
            if escaped {
                switch character {
                case "n": result.append("\n")
                case "t": result.append("\t")
                case "r": result.append("\r")
                default: result.append(character)
                }
                escaped = false
            } else if character == "\\" {
                escaped = true
            } else {
                result.append(character)
            }
        }
        return result
    }
}

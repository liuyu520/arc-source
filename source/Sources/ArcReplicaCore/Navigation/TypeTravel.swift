import Foundation

public struct TypeTravelMatch: Equatable, Sendable, Identifiable {
    public enum Kind: String, Equatable, Sendable {
        case tab
        case folder
        case space
    }
    public var id: UUID
    public var kind: Kind
    public var title: String
    public var detail: String
    public init(id: UUID, kind: Kind, title: String, detail: String) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
    }
}

/// Ranks the current sidebar. Prefixes beat substrings; the current Space stays ahead of other Spaces.
public enum TypeTravel {
    public static func matches(in state: BrowserState, query: String, limit: Int = 8) -> [TypeTravelMatch] {
        guard !query.isEmpty, limit > 0 else { return [] }
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return [] }
        typealias Ranked = (score: Int, match: TypeTravelMatch)
        var ranked: [Ranked] = []
        var cutoff: Ranked?
        func precedes(_ score: Int, _ title: String, _ other: Ranked) -> Bool {
            score == other.score ? title.localizedStandardCompare(other.match.title) == .orderedAscending : score < other.score
        }
        func add(_ score: Int, id: UUID, kind: TypeTravelMatch.Kind, title: String, detail: @autoclosure () -> String) {
            if let cutoff, !precedes(score, title, cutoff) { return }
            ranked.append((score, TypeTravelMatch(id: id, kind: kind, title: title, detail: detail())))
            // Stable pruning keeps earlier ties, just like sorting the entire sidebar once.
            if ranked.count - limit >= limit {
                ranked.sort { precedes($0.score, $0.match.title, $1) }
                ranked.removeLast(ranked.count - limit)
                cutoff = ranked.last
            }
        }
        for tab in state.tabs where tab.spaceID == state.currentSpaceID || tab.location == .favorite {
            if let score = score(needle, in: tab.title) {
                add(score, id: tab.id, kind: .tab, title: tab.title, detail: tab.displayHost ?? "")
            } else if (cutoff?.score ?? 3) >= 2 {
                let host = tab.displayHost ?? ""
                let extra = min(score(needle, in: host) ?? 2, score(needle, in: tab.url) ?? 2)
                if extra < 2 { add(2 + extra, id: tab.id, kind: .tab, title: tab.title, detail: host) }
            }
        }
        for folder in state.folders where folder.spaceID == state.currentSpaceID {
            guard let score = score(needle, in: folder.title) else { continue }
            add(score + 10, id: folder.id, kind: .folder, title: folder.title, detail: "文件夹")
        }
        for space in state.spaces {
            guard let score = score(needle, in: space.title) else { continue }
            let penalty = space.id == state.currentSpaceID ? 20 : 30
            add(score + penalty, id: space.id, kind: .space, title: space.title, detail: "Space")
        }
        return ranked.sorted { precedes($0.score, $0.match.title, $1) }.prefix(limit).map(\.match)
    }

    private static func score(_ needle: String, in text: String) -> Int? {
        let folded = text.lowercased()
        if folded.hasPrefix(needle) { return 0 }
        return folded.contains(needle) ? 1 : nil
    }
}

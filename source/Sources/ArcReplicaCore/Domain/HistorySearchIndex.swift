import Darwin
import Foundation
import os

public struct HistorySearchIndex: Sendable {
    private struct SearchText: Equatable, Sendable {
        let text: String
        let ascii: Bool

        init(_ text: String) {
            self.text = text
            ascii = text.utf8.allSatisfy { $0 < 128 }
        }

        func contains(_ word: SearchText) -> Bool {
            // Words contain no whitespace, so an ASCII match never splits a CR/LF grapheme.
            // Keep Swift's character-boundary and canonical-equivalence rules for Unicode.
            guard ascii && word.ascii else { return text.contains(word.text) }
            var haystackText = text
            var needleText = word.text
            return haystackText.withUTF8 { haystack in
                needleText.withUTF8 { needle in
                    memmem(haystack.baseAddress, haystack.count, needle.baseAddress, needle.count) != nil
                }
            }
        }
    }

    private struct CompleteMatches: Sendable {
        let query: String
        let words: [SearchText]
        let rows: [Int]

        func covers(_ query: [SearchText]) -> Bool {
            query.count >= words.count && zip(words, query).allSatisfy { $1.text.hasPrefix($0.text) }
        }
    }

    private struct Cache: Sendable {
        var folded: [SearchText] = []
        // Keep a few recent sparse searches for further typing, backspace and view redraws.
        var recent: [CompleteMatches] = []
    }

    private struct Profile: Sendable {
        let entries: [HistoryEntry]
        let cache = OSAllocatedUnfairLock(initialState: Cache())
    }
    private let profiles: [UUID: Profile]
    private static let foldingOptions: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
    private let locale: Locale
    private let standardASCIICase: Bool

    public init(_ entries: [HistoryEntry]) {
        self.init(entries, locale: .current)
    }

    public init(_ entries: [HistoryEntry], locale: Locale) {
        self.locale = locale
        standardASCIICase = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".folding(options: Self.foldingOptions, locale: locale)
            == "abcdefghijklmnopqrstuvwxyz"
        profiles = Dictionary(grouping: entries, by: \.profileID).mapValues { Profile(entries: $0) }
    }

    public func search(profileID: UUID, query: String, limit: Int = 200, excluding urls: Set<String>? = nil)
        -> [HistoryEntry]
    {
        guard limit > 0, let profile = profiles[profileID] else { return [] }
        if query.isEmpty { return urls == nil ? Array(profile.entries.prefix(limit)) : [] }
        return profile.cache.withLock { cache in
            let hit = cache.recent.last { $0.query == query }
            let words = hit?.words ?? fold(query).split(whereSeparator: \.isWhitespace).map { SearchText(String($0)) }
            guard !words.isEmpty else { return urls == nil ? Array(profile.entries.prefix(limit)) : [] }
            let source = hit ?? cache.recent.last { $0.covers(words) }
            let exact = hit != nil || source?.words == words
            func scan(_ rows: some Sequence<Int>) -> [HistoryEntry] {
                var seen = urls
                var matches: [HistoryEntry] = []
                var matchingRows: [Int] = []
                for index in rows {
                    let entry = profile.entries[index]
                    if index == cache.folded.count {
                        cache.folded.append(SearchText(fold(entry.title + " " + entry.url)))
                    }
                    guard exact || words.allSatisfy({ cache.folded[index].contains($0) }) else { continue }
                    // Record text matches before applying this caller's exclusions or limit.
                    if !exact && matchingRows.count <= 64 { matchingRows.append(index) }
                    guard seen?.insert(entry.url).inserted != false else { continue }
                    matches.append(entry)
                    if matches.count == limit { return matches }
                }
                if !exact, matchingRows.count <= 64, query.utf8.count <= 256 {
                    if cache.recent.count == 4 { cache.recent.removeFirst() }
                    cache.recent.append(CompleteMatches(query: query, words: words, rows: matchingRows))
                }
                return matches
            }
            if let source { return scan(source.rows) }
            return scan(profile.entries.indices)
        }
    }

    private func fold(_ text: String) -> String {
        if standardASCIICase, text.utf8.allSatisfy({ $0 < 128 }) { return text.lowercased() }
        return text.folding(options: Self.foldingOptions, locale: locale)
    }
}

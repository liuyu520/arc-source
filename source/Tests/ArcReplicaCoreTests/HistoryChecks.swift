import ArcReplicaCore
import Foundation

func runHistoryChecks() throws {
    var state = BrowserState.fresh()
    let profileA = state.currentSpace.profileID
    let spaceA = state.currentSpaceID
    state.profiles[0].historyLimitOverride = 3
    let tabA = state.open(URL(string: "https://a.example.test")!)
    for i in 0..<5 {
        state.navigate(tabA, to: "https://a.example.test/\(i)", title: i == 4 ? "Café 中文 Guide" : "Other")
    }
    let profileB = state.addProfile(name: "History B")
    state.addSpace(title: "History B", profileID: profileB)
    let tabB = state.open(URL(string: "https://b.example.test")!)
    state.navigate(tabB, to: "https://b.example.test/one", title: "Private B")
    state.switchSpace(spaceA)
    state.navigate(tabA, to: "https://a.example.test/4", title: "Café 中文 Guide")
    check(
        "History retention is scoped per Profile",
        state.history.filter { $0.profileID == profileA }.count == 3
            && state.history.contains { $0.profileID == profileB })
    let index = HistorySearchIndex(state.history)
    check(
        "History search normalizes case and accents",
        index.search(profileID: profileA, query: "cafe GUIDE").count == 1)
    check(
        "History search handles Unicode terms",
        index.search(profileID: profileA, query: "中文 guide").count == 1)
    check(
        "History search does not expose another Profile",
        index.search(profileID: profileA, query: "Private B").isEmpty)
    check(
        "History search honors a UI page limit",
        index.search(profileID: profileA, query: "", limit: 2).count == 2)
    let pages = ["Guide One", "Guide Again", "👨‍👩‍👦 Guide", "Unique Last"].enumerated().map { i, title in
        HistoryEntry(profileID: profileA, url: "https://example.test/\(max(1, i))", title: title, visitedAt: Date())
    }
    let partial = HistorySearchIndex(pages)
    check("Later searches extend the cached prefix and preserve URL exclusions",
          partial.search(profileID: profileA, query: "guide", limit: 1, excluding: []) == [pages[0]]
            && partial.search(profileID: profileA, query: "guide", excluding: [pages[0].url]) == [pages[2]]
            && partial.search(profileID: profileA, query: "last") == [pages[3]])
    check("History matches whole graphemes and keeps empty-query behavior for the library and palette",
          partial.search(profileID: profileA, query: "👨").isEmpty
              && partial.search(profileID: profileA, query: "👨‍👩‍👦 guide") == [pages[2]]
              && partial.search(profileID: profileA, query: " ", limit: 1) == [pages[0]]
              && partial.search(profileID: profileA, query: " ", excluding: []).isEmpty)
    let localized = ["I TITLE", "İzmir", "ışık", "Cafe\u{301} 主页", "A-Z_09"].enumerated().map { i, title in
        HistoryEntry(profileID: profileA, url: "https://example.test/\(i)", title: title, visitedAt: .distantPast)
    }
    for identifier in ["en_US", "tr_TR", "az_AZ", "lt_LT"] {
        let locale = Locale(identifier: identifier)
        let index = HistorySearchIndex(localized, locale: locale)
        func folded(_ value: String) -> String { value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: locale) }
        check("History search matches Foundation case and accent folding for \(identifier)",
              ["i", "I", "İ", "ı", "title", "izmir", "cafe", "主页", "a-z_09"].allSatisfy { query in
                  index.search(profileID: profileA, query: query) == localized.filter {
                      folded($0.title + " " + $0.url).contains(folded(query))
                  }
              })
    }
    let sparse = HistorySearchIndex(pages)
    check("Narrowing an exhausted history search reconsiders excluded and duplicate URLs",
          sparse.search(profileID: profileA, query: "gui", excluding: [pages[0].url]) == [pages[2]]
              && sparse.search(profileID: profileA, query: "guide ag") == [pages[1]]
              && sparse.search(profileID: profileA, query: "gui") == Array(pages.prefix(3)))
    let many = (0..<80).map { i in
        HistoryEntry(profileID: profileA, url: "https://history.example.test/\(i)",
                     title: i == 79 ? "Common Late" : "Common", visitedAt: Date())
    }
    let broad = HistorySearchIndex(many)
    check("Partial or oversized searches never hide a later history match",
          broad.search(profileID: profileA, query: "co", limit: 1) == [many[0]]
              && broad.search(profileID: profileA, query: "com", limit: 100) == many
              && broad.search(profileID: profileA, query: "common late") == [many[79]])
    let decoded = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    check(
        "History settings survive session restoration",
        decoded.profiles.first?.historyLimitOverride == 3 && decoded.history == state.history)
}

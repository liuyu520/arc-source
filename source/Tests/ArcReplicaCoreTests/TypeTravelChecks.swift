import ArcReplicaCore
import Foundation

func runTypeTravelChecks() throws {
    var state = BrowserState.fresh()
    let space = state.currentSpaceID
    state.spaces[0].title = "Personal"
    let github = state.open(URL(string: "https://github.com/example")!, now: Date(timeIntervalSince1970: 1))
    if let index = state.tabs.firstIndex(where: { $0.id == github }) { state.tabs[index].title = "GitHub" }
    state.folders.append(TabFolder(spaceID: space, title: "Reading"))
    let work = UUID()
    state.spaces.append(
        Space(id: work, profileID: state.currentSpace.profileID, title: "Work", icon: "circle"))
    let matches = TypeTravel.matches(in: state, query: "git")
    check("Type travel prefers the tab prefix", matches.first?.id == github && matches.first?.kind == .tab)
    check("Type travel finds a folder", TypeTravel.matches(in: state, query: "read").first?.kind == .folder)
    check(
        "Type travel finds another Space", TypeTravel.matches(in: state, query: "work").first?.kind == .space)
    check("Type travel ignores a blank query", TypeTravel.matches(in: state, query: "  ").isEmpty)
    for title in ["Item 20", "Item 2", "Item 10", "Item 3", "Item 2", "Later item", "Item 1"] {
        _ = state.open(URL(string: "https://item.example.test/")!, title: title)
    }
    let all = TypeTravel.matches(in: state, query: "item", limit: .max)
    let two = state.tabs.filter { $0.title == "Item 2" }.map(\.id)
    check("A bounded sidebar search preserves numeric title order and earlier equal-rank ties",
          TypeTravel.matches(in: state, query: "item", limit: 3) == Array(all.prefix(3))
              && all.prefix(3).map(\.title) == ["Item 1", "Item 2", "Item 2"]
              && Array(all.dropFirst().prefix(2)).map(\.id) == two)
    check("Searching a host preserves its displayed detail and honors a zero limit",
          TypeTravel.matches(in: state, query: "item.example").first?.detail == "item.example.test"
              && TypeTravel.matches(in: state, query: "item", limit: 0).isEmpty)
}

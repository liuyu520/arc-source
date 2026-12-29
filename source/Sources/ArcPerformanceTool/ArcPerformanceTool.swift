import ArcReplicaCore
import CryptoKit
import Foundation

/// Synthetic model/storage measurements, not browser startup or renderer-memory measurements.
@main struct ArcPerformanceTool {
    struct Measurement: Encodable {
        let samples: Int
        let median_ms: Double
        let p95_ms: Double
        let checksum: Int
    }
    struct Dataset: Encodable {
        let tabs: Int
        let folders: Int
        let serialized_bytes: Int
        let index_build: Measurement
        let cold_sidebar_tree: Measurement
        let validation: Measurement
        let sidebar_tree: Measurement
        let lookup_all_tabs: Measurement
        let url_preview_scan: Measurement
        let url_preview_indexed: Measurement
        let url_index_build: Measurement
        let visit_index_build: Measurement
        let trim_50_pages: Measurement
        let navigation_transaction: Measurement
        let type_travel: Measurement
        let reorder_today: Measurement
        let delete_space: Measurement
        let workspace_snapshot_and_apply: Measurement
        let atomic_session_save: Measurement
    }

    static func measure(_ samples: Int = 30, _ work: () throws -> Int) rethrows -> Measurement {
        try measure(samples, prepare: {}, work)
    }

    static func measure(_ samples: Int, prepare: () throws -> Void, _ work: () throws -> Int) rethrows -> Measurement {
        var times: [Double] = []
        var checksum = 0
        try prepare()
        _ = try work()  // Warm the code path before collecting samples.
        for _ in 0..<samples {
            try prepare()
            let start = DispatchTime.now().uptimeNanoseconds
            checksum &+= try work()
            times.append(Double(DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
        }
        times.sort()
        return Measurement(
            samples: samples, median_ms: times[samples / 2],
            p95_ms: times[min(samples - 1, Int(ceil(Double(samples) * 0.95)) - 1)], checksum: checksum)
    }

    static func fixture(_ count: Int) -> BrowserState {
        let first = BrowserProfile(id: ArcIdentity.uuid("bench-profile-a"), name: "Synthetic A")
        let second = BrowserProfile(id: ArcIdentity.uuid("bench-profile-b"), name: "Synthetic B")
        let spaces = (0..<3).map { index -> Space in
            var space = Space(
                profileID: index == 2 ? second.id : first.id, title: "Space \(index)", icon: "globe",
                color: "DBD4EF")
            space.id = ArcIdentity.uuid("bench-space-\(index)")
            return space
        }
        var state = BrowserState(profiles: [first, second], spaces: spaces, currentSpaceID: spaces[0].id)
        for index in 0..<(count / 10) {
            var folder = TabFolder(spaceID: spaces[(index / 5) % 3].id, title: "Folder \(index)")
            folder.id = ArcIdentity.uuid("bench-folder-\(index)")
            if index % 5 != 0 { folder.parentID = state.folders.last?.id }
            state.folders.append(folder)
        }
        let firstFolders = Dictionary(grouping: state.folders, by: \.spaceID).compactMapValues { $0.first?.id }
        for index in 0..<count {
            let space = spaces[index % 3]
            var tab = BrowserTab(
                spaceID: space.id, profileID: space.profileID,
                title: "Tab \(index)", url: "https://fixture.example.test/\(index)",
                now: Date(timeIntervalSince1970: 1_800_000_000))
            tab.id = ArcIdentity.uuid("bench-tab-\(index)")
            if index % 11 == 0 {
                tab.location = .favorite
            } else if index % 3 != 0 {
                tab.location = .pinned
                tab.folderID = firstFolders[space.id]
            }
            state.tabs.append(tab)
        }
        state.select(state.tabs[0].id)
        return state
    }

    static func main() throws {
        let temporary = FileManager.default.temporaryDirectory.appendingPathComponent(
            "arc-model-bench-\(UUID())")
        defer { try? FileManager.default.removeItem(at: temporary) }
        func deleteSpace(in state: BrowserState) -> Measurement {
            measure(7) {
                var copy = state
                copy.deleteSpace(state.spaces[1].id)
                return copy.tabs.count + copy.archive.count
            }
        }
        var datasets: [Dataset] = []
        for count in [100, 500, 1000] {
            let state = fixture(count)
            try state.validate()
            let repository = StateRepository(file: temporary.appendingPathComponent("\(count)/session.json"))
            let indexBuild = measure { BrowserStateIndex(state).tabs.count }
            let readIndex = BrowserStateIndex(state)
            let sidebarIndex = BrowserSidebarIndex(state, identities: readIndex)
            let validation = try measure {
                try state.validate()
                return state.tabs.count
            }
            func walkSidebar(_ sidebarIndex: BrowserSidebarIndex) -> Int {
                var total = 0
                for space in state.spaces {
                    for parent in [UUID?](arrayLiteral: nil)
                        + state.folders.filter({ $0.spaceID == space.id }).map({ Optional($0.id) })
                    {
                        for location in TabLocation.allCases {
                            let entries = sidebarIndex.entries(
                                in: space.id, parentID: parent, location: location)
                            total &+= entries.count + (entries.first?.sortIndex ?? 0)
                        }
                    }
                }
                return total
            }
            let sidebar = measure { walkSidebar(sidebarIndex) }
            let coldSidebar = measure { walkSidebar(BrowserSidebarIndex(state)) }
            let lookup = measure { state.tabs.reduce(0) { $0 + (readIndex.tabs[$1.id]?.title.count ?? 0) } }
            let target = URL(string: state.tabs[(count / 2 / 3) * 3].url)!
            func preview(_ index: TabURLIndex?) -> Int {
                state.openPlan(for: target, from: state.currentSpaceID, index: index).tabID != nil ? 1 : 0
            }
            let urls = TabURLIndex(state.tabs)
            let urlScan = measure { preview(nil) }
            let urlIndexed = measure { preview(urls) }
            let urlBuild = measure { preview(TabURLIndex(state.tabs)) }
            let visits = PageVisitIndex(tabs: state.tabs, foreground: state.presentedTabIDs)
            let indexVisits = measure {
                PageVisitIndex(tabs: state.tabs, foreground: state.presentedTabIDs).rank(of: state.tabs[1].id)
            }
            let pages = Array(state.tabs.prefix(50))
            let settled = Date(timeIntervalSince1970: 1_800_010_000)
            let trim = measure {
                state.retainedTabIDs(from: pages, now: settled, visits: visits).count
            }
            let transaction = try measure {
                var copy = state
                copy.navigate(
                    state.tabs.last!.id, to: "https://fixture.example.test/new", title: "Updated",
                    recordHistory: false)
                try copy.validate()
                return copy.tabs.last!.title.count
            }
            let save = try measure(10) {
                try repository.save(state)
                return state.tabs.count
            }
            let today = state.visibleTabs.filter { $0.location == .today }
            let reorder = try measure {
                var copy = state
                copy.reorder(today.last!.id, before: today[0].id)
                try copy.validate()
                return copy.tab(today[0].id)?.sortIndex ?? -1
            }
            let travel = measure {
                TypeTravel.matches(in: state, query: "tab").reduce(0) { $0 + $1.title.utf8.count }
            }
            let reconcile = try measure(10) {
                let copy = try ArcWorkspaceSnapshot(state).applying(to: state, incoming: state, now: .distantPast)
                precondition(copy.tabs.map(\.id) == state.tabs.map(\.id))
                return copy.tabs.count
            }
            datasets.append(
                Dataset(
                    tabs: count, folders: state.folders.count,
                    serialized_bytes: try JSONEncoder().encode(state).count, index_build: indexBuild,
                    cold_sidebar_tree: coldSidebar,
                    validation: validation,
                    sidebar_tree: sidebar, lookup_all_tabs: lookup, url_preview_scan: urlScan,
                    url_preview_indexed: urlIndexed, url_index_build: urlBuild,
                    visit_index_build: indexVisits, trim_50_pages: trim,
                    navigation_transaction: transaction, type_travel: travel, reorder_today: reorder,
                    delete_space: deleteSpace(in: state),
                    workspace_snapshot_and_apply: reconcile,
                    atomic_session_save: save))
        }
        var browsing = fixture(100)
        let profile = browsing.currentSpace.profileID
        let history = (0..<10_000).map { index in
            HistoryEntry(
                profileID: profile, url: "https://fixture.example.test/\(index)",
                title: "History item \(index)", visitedAt: Date(timeIntervalSince1970: Double(index)))
        }
        let prefixes = ["h", "hi", "his", "hist", "histo", "histor", "history"]
        let openURLs: Set<String> = [history[0].url]
        let rebuild = measure(7) {
            prefixes.reduce(0) {
                $0
                    + PaletteHistory.candidates(
                        entries: history, profileID: profile, query: $1, excluding: openURLs
                    ).count
            }
        }
        let reuse = measure(7) {
            let index = HistorySearchIndex(history)
            return prefixes.reduce(0) {
                $0 + index.search(profileID: profile, query: $1, limit: 4, excluding: openURLs).count
            }
        }
        let warmHistory = HistorySearchIndex(history)
        let coldSparse = measure(7) {
            HistorySearchIndex(history).search(profileID: profile, query: "9999", limit: 4, excluding: openURLs).count
        }
        browsing.profiles[0].historyLimitOverride = history.count
        let active = browsing.tabs[0].id
        browsing.history = history
        let visit = measure {
            var copy = browsing
            copy.navigate(active, to: history.last!.url, title: "Revisited")
            return copy.history.count + (copy.history.first?.title.count ?? 0)
        }
        let sparse = measure(7) {
            ["9999", "absent"].reduce(0) {
                $0 + warmHistory.search(profileID: profile, query: $1, limit: 4, excluding: openURLs).count
            }
        }
        let sparsePrefixes = ["999", "9999", "99999", "999999"]
        let refineHistory = measure(11) {
            sparsePrefixes.reduce(0) {
                $0 + warmHistory.search(profileID: profile, query: $1, limit: 4, excluding: openURLs).count
            }
        }
        let large = fixture(6000)
        let removed = large.spaces[1].id
        let repository = StateRepository(file: temporary.appendingPathComponent("delete/session.json"))
        let deleteAndSave = try measure(5, prepare: { try repository.save(large) }) {
            var next = large
            next.deleteSpace(removed)
            try next.validate()
            try repository.save(next)
            return next.tabs.count + next.archive.count
        }
        let reopened = try repository.load()
        let backup = try StateRepository(file: repository.backup).load()
        precondition(reopened?.spaces.contains { $0.id == removed } == false && backup == large)
        struct Report: Encodable {
            let kind = "synthetic_core_benchmark"
            let measured_scope =
                "synthetic workspace mutations, sidebar and history queries, validation, lookups and atomic storage"
            let os = ProcessInfo.processInfo.operatingSystemVersionString
            let executable_sha256: String
            let fixture_format_version = 2
            let datasets: [Dataset]
            let delete_space_in_6000_tabs: Measurement
            let delete_space_validate_and_save_in_6000_tabs: Measurement
            let palette_history_rebuild_per_prefix: Measurement
            let palette_history_reuse_across_prefixes: Measurement
            let palette_history_cold_sparse: Measurement
            let palette_history_warm_sparse_and_missing: Measurement
            let palette_history_refine_sparse: Measurement
            let record_visit_in_10000_history: Measurement
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(
            String(
                decoding: try encoder.encode(
                    Report(
                        executable_sha256: SHA256.hash(
                            data: try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[0]))
                        ).map { String(format: "%02x", $0) }.joined(), datasets: datasets,
                        delete_space_in_6000_tabs: deleteSpace(in: large),
                        delete_space_validate_and_save_in_6000_tabs: deleteAndSave,
                        palette_history_rebuild_per_prefix: rebuild,
                        palette_history_reuse_across_prefixes: reuse, palette_history_cold_sparse: coldSparse,
                        palette_history_warm_sparse_and_missing: sparse,
                        palette_history_refine_sparse: refineHistory, record_visit_in_10000_history: visit)), as: UTF8.self))
    }
}

import ArcReplicaCore
import Foundation

func runArcImportChecks() throws {
    func json(_ value: Any) throws -> JSONValue {
        try JSONDecoder().decode(
            JSONValue.self, from: JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed]))
    }
    let home = "thebrowser.company.defaultPersonalSpaceID"
    let other = "BB000000-0000-0000-0000-000000000001"
    let root1 = "root:pinned:1"
    let root2 = "root:today:1"
    let root3 = "root:pinned:2"
    let root4 = "root:today:2"
    let favorites = "root:favorites"
    func node(
        _ id: String, _ data: [String: Any], _ parent: String?, _ children: [String] = [],
        _ title: String? = nil
    ) -> [String: Any] {
        [
            "id": id, "data": data, "parentID": parent as Any? ?? NSNull(), "childrenIds": children,
            "title": title as Any? ?? NSNull(), "createdAt": 100.25,
            "unknownFutureSetting": ["nested": [true, 1, "kept"]],
        ]
    }
    func tab(_ id: String, _ parent: String, _ title: String? = nil) -> [String: Any] {
        node(
            id,
            [
                "tab": [
                    "savedURL": "https://example.test/" + id, "savedTitle": "Page " + id,
                    "timeLastActiveAt": 20.25, "savedMuteStatus": "mute",
                ]
            ], parent, [], title)
    }
    let sourceItems: [(String, [String: Any])] = [
        (
            root1,
            node(
                root1, ["itemContainer": ["containerType": ["spaceItems": ["_0": home]]]], nil,
                ["first", "folder", "group", "easel"])
        ),
        (root2, node(root2, ["itemContainer": [:]], nil, ["today"])),
        (root3, node(root3, ["itemContainer": [:]], nil, [])),
        (root4, node(root4, ["itemContainer": [:]], nil, [])),
        (favorites, node(favorites, ["itemContainer": [:]], nil, ["favorite"])),
        ("first", tab("first", root1, "My title")),
        ("folder", node("folder", ["list": [:]], root1, ["nested"], "Folder")),
        ("nested", node("nested", ["list": [:]], "folder", ["deep"], "Nested")),
        ("deep", tab("deep", "nested")),
        (
            "group",
            node(
                "group",
                [
                    "splitView": [
                        "layoutOrientation": "vertical",
                        "itemWidthFactors": ["left", 0.2, "middle", 0.3, "right", 0.5],
                        "focusItemID": "middle",
                    ]
                ], root1, ["left", "middle", "right"])
        ),
        ("left", tab("left", "group")), ("middle", tab("middle", "group")), ("right", tab("right", "group")),
        ("today", tab("today", root2)), ("favorite", tab("favorite", favorites)),
        (
            "easel",
            node(
                "easel", ["easel": ["easelID": "opaque-easel", "title": "Drawing", "unknown": ["a": 1.0]]],
                root1)
        ),
    ]
    let nativeSpaces: [Any] = [
        other,
        [
            "id": other, "title": "Other", "profile": ["custom": "Profile 1"],
            "containerIDs": ["pinned", root3, "unpinned", root4],
        ], home,
        [
            "id": home, "profile": ["default": true], "containerIDs": ["pinned", root1, "unpinned", root2],
            "customInfo": ["iconType": ["icon": "planet"]],
        ],
    ]
    var sidebar: [String: Any] = [
        "version": 1,
        "sidebar": [
            "containers": [
                ["global": [:]],
                [
                    "spaces": nativeSpaces, "items": sourceItems.flatMap { [$0.0, $0.1] as [Any] },
                    "topAppsContainerIDs": [["default": true], favorites],
                ],
            ]
        ], "firebaseSyncState": ["syncData": ["orderedSpaceIDs": ["value": [home, other]]]],
        "futureTopLevel": ["preserve": true],
    ]
    let windows: [String: Any] = [
        "version": 1, "lastFocusedSpaceID": home,
        "sidebarViewPreferences": ["sidebarWidth": 277, "sidebarMode": "anchored"],
        "windows": [
            [
                "focusedSpaceID": home, "expandedItems": ["folder"], "sidebarWidth": 277,
                "contents": [
                    "splitViewState": ["focusedContentID": "content"],
                    "windowContentSidebarItemMap": ["keysToValues": ["content", "first"]],
                ],
            ]
        ],
    ]
    let routing: [String: Any] = [
        "version": 1, "defaultDestination": ["littleArc": ["_0": ["mostRecent": [:]]]],
        "rules": [
            [
                "sourceComponents": [
                    ["componentType": ["urlMatch": ["_0": ["contains": [:]], "_1": "example.test"]]]
                ], "destination": ["space": ["_0": ["mostRecent": [:]]]],
            ]
        ],
    ]
    let documents = [
        "StorableSidebar.json": try json(sidebar), "StorableWindows.json": try json(windows),
        "StorableLinkRouting.json": try json(routing),
        "StorableArchiveItems.json": try json([
            "items": [
                "old-pin",
                [
                    "sidebarItem": node(
                        "old-pin",
                        [
                            "tab": [
                                "savedURL": "https://archive.example.test",
                                "customInfo": ["iconType": ["emoji_v2": "📚"]],
                            ]
                        ], nil),
                    "source": ["space": ["_0": home]], "reason": "auto",
                ],
                "little-arc-item",
                [
                    "sidebarItem": node("little-arc-item", ["tab": ["savedURL": "https://small.example.test"]], nil),
                    "source": ["littleArc": [:]], "reason": "manual",
                ] as [String: Any],
            ] as [Any]
        ]),
    ]
    let pref: [String: JSONValue] = [
        "autoArchiveTimeThreshold": .string("never"),
        "autoArchiveTimeThresholdsPerProfile": .string(
            #"{"thresholds":[{"custom":"Profile 1"},"twentyFourHours"]}"#),
    ]
    let chromium = [
        "Default": try json([
            "default_search_provider_data": [
                "mirrored_template_url_data": ["url": "https://search.example.test/?q={searchTerms}"]
            ], "intl": ["selected_languages": "zh-CN,en"],
        ])
    ]
    let imported = try ArcConfigurationImporter.decode(
        documents: documents, preferences: pref, chromium: chromium,
        now: Date(timeIntervalSince1970: 1_800_000_000))
    var state = imported.state
    check(
        "Arc import non-UUID identity deterministic",
        ArcIdentity.uuid(home) == ArcIdentity.uuid(home) && state.spaces[0].id == ArcIdentity.uuid(home))
    check("Arc import native UUID identity retained", state.spaces[1].id.uuidString == other)
    check("Arc import authoritative Space order", state.spaces.map(\.arcID) == [home, other])
    check(
        "Arc import default and custom Profiles",
        state.profiles.count == 2
            && Set(state.profiles.compactMap(\.arcProfilePath)) == ["Default", "Profile 1"])
    check(
        "Arc import nested folder hierarchy",
        state.folders.first { $0.arcID == "nested" }?.parentID == ArcIdentity.uuid("folder"))
    check(
        "Arc import original folder expansion",
        state.folders.first { $0.arcID == "folder" }?.collapsed == false
            && state.folders.first { $0.arcID == "nested" }?.collapsed == true)
    check(
        "Arc import mixed sidebar order",
        state.sidebarEntries().map(\.id) == ["first", "folder", "group", "easel"].map(ArcIdentity.uuid))
    check(
        "Arc import three pane split and ratios",
        state.splitGroups?.first?.tabIDs == ["left", "middle", "right"].map(ArcIdentity.uuid)
            && state.splitGroups?.first?.widthFactors == [0.2, 0.3, 0.5]
            && state.splitGroups?.first?.horizontal == false)
    check(
        "Arc import custom titles and mute",
        state.tab(ArcIdentity.uuid("first"))?.customTitle == "My title"
            && state.tab(ArcIdentity.uuid("first"))?.muted == true)
    check(
        "Arc import native reference-date timestamps",
        state.tab(ArcIdentity.uuid("first"))?.pinnedURL == "https://example.test/first"
            && state.tab(ArcIdentity.uuid("deep"))?.lastUsedAt == Date(timeIntervalSinceReferenceDate: 20.25))
    check(
        "Arc import current item and width", state.selectedTab?.arcID == "first" && state.sidebarWidth == 277)
    check("Arc import original archive setting", state.archiveAfterHours == 0)
    check(
        "Arc imports the named Profile's own 24-hour override",
        state.archiveAfterHours(for: state.spaces[1].profileID) == 24)
    check(
        "Arc import search provider and language",
        state.searchURL("中文 & words")?.host == "search.example.test"
            && state.profiles[0].preferredLanguages == "zh-CN,en")
    check(
        "Arc import full unknown document retention",
        state.arcImport?.rawDocuments["StorableSidebar.json"]?["futureTopLevel"]["preserve"].bool == true)
    check(
        "Arc import Easel retained",
        state.arcItems?.first?.kind == "easel" && state.arcItems?.first?.arcID == "easel")
    // Only a run that actually carried records over may suppress the first-launch takeover.
    check("Fresh import has no offline data yet", !state.arcImportHasOfflineData)
    state.arcImport?.offlineArchiveAt = now
    check("Archive timestamp alone is not offline data", !state.arcImportHasOfflineData)
    state.arcImport?.importedHistory = 3
    check("Imported records mark the takeover complete", state.arcImportHasOfflineData)
    state.arcImport?.importedHistory = 0
    let report = try ArcConfigurationVerifier.verify(state)
    check("Arc import independent structural verification", report.failed == 0)
    var reordered = state
    reordered.reorder(ArcIdentity.uuid("today"), before: ArcIdentity.uuid("first"))
    let folder = ArcIdentity.uuid("folder")
    check("Dragging into pinned tabs preserves mixed ranks, nested entries and split membership",
          reordered.sidebarEntries().map(\.id) == ["today", "first", "folder", "group", "easel"].map(ArcIdentity.uuid)
            && reordered.sidebarEntries(parentID: folder).map(\.id) == state.sidebarEntries(parentID: folder).map(\.id)
            && reordered.splitGroups?.first?.tabIDs == state.splitGroups?.first?.tabIDs)
    check("Imported Little Arc archives retain their source for filtering",
          state.archive.filter { $0.fromLittleArc == true }.map(\.id) == [ArcIdentity.uuid("little-arc-item")])
    let restored = state.restore(ArcIdentity.uuid("old-pin"))
    check(
        "Restoring an imported archive item retains its custom icon",
        restored.flatMap { state.tab($0)?.arcIcon } == .object(["emoji_v2": .string("📚")]))
    var inherited = try ArcConfigurationImporter.decode(
        documents: documents, preferences: ["autoArchiveTimeThreshold": .string("twentyFourHours")]
    ).state
    inherited.profiles.reverse()
    inherited.setArchiveAfterHours(168, for: inherited.defaultProfile.id)
    check(
        "Imported Profiles without overrides follow Default regardless of Space order",
        inherited.defaultProfile.arcProfilePath == "Default"
            && inherited.profiles[0].archiveHoursOverride == nil
            && inherited.archiveAfterHours(for: inherited.profiles[0].id) == 168)
    state.setIcon(nil, for: .space(state.currentSpaceID))
    check(
        "Clearing an imported Space icon also clears the duplicated symbol fallback",
        state.currentSpace.arcIcon == nil && state.currentSpace.icon == "square.stack")
    state.navigate(ArcIdentity.uuid("deep"), to: "https://example.test/login", title: "Login")
    check(
        "Arc imported pinned label survives redirects",
        state.tab(ArcIdentity.uuid("deep"))?.title == "Page deep")
    if case .space(let id) = state.externalDestination(URL(string: "https://example.test/path")!) {
        check("Arc native link rule most recent Space", id == state.currentSpaceID)
    } else {
        check("Arc native link rule most recent Space", false)
    }
    if case .littleArc = state.externalDestination(URL(string: "https://outside.test/path")!) {
        check("Arc native default Little Arc", true)
    } else {
        check("Arc native default Little Arc", false)
    }
    do {
        let outside = URL(string: "https://outside.test/path")!
        let inside = URL(string: "https://example.test/path")!
        var links = state
        func small(_ url: URL, external: Bool = true) -> Bool {
            links.openPlan(for: url, from: links.currentSpaceID, external: external).littleArc
        }
        check("Little Arc default is external only", small(outside) && !small(outside, external: false))
        links.littleArcExternalLinks = false
        let saved = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(links))
        check("Turning off an imported Little Arc default persists",
              !small(outside) && saved.littleArcExternalLinks == false && !saved.opensExternalLinksInLittleArc)
        links.littleArcExternalLinks = true
        check("An imported Space rule beats the Little Arc switch", !small(inside) && small(outside))
        links.routingRules = [
            RoutingRule(hostSuffix: "example.test", spaceID: links.currentSpaceID, opensInLittleArc: true),
            RoutingRule(hostSuffix: "outside.test", spaceID: links.currentSpaceID)
        ]
        check("Local overrides beat both imported routes and defaults", small(inside) && !small(outside))
        links.littleArcExternalLinks = false
        check("An explicit Little Arc rule remains available when the default is off", small(inside))
        links = state
        links.arcImport?.rawPreferences["openExternalLinksInLittleBrowserEnabled"] = .bool(false)
        links.arcImport?.rawPreferences["globalLittleBrowserHotkeyEnabled"] = .bool(false)
        links.arcImport?.rawPreferences["optionCommandClickLittleArcEntryPointEnabled"] = .bool(false)
        links.arcImport?.rawPreferences["autoArchiveLittleArcTimeThreshold"] = .string("oneHour")
        check("Little Arc inherits all four native preferences", !small(outside)
              && !links.usesGlobalLittleArcShortcut && !links.usesLittleArcModifierClick
              && links.littleArcInterval == .oneHour)
        links = .fresh()
        check("Fresh sessions match the Little Arc switch defaults", !small(outside)
              && links.usesGlobalLittleArcShortcut && links.usesLittleArcModifierClick
              && links.littleArcInterval == .sixHours)
        links.littleArcExternalLinks = true
        check("External links work without imported route documents", small(outside) && !small(outside, external: false))
    }
    state.select(ArcIdentity.uuid("group"))
    check(
        "Arc split group restores focus",
        state.selectedTab?.arcID == "middle" && state.activeSplitGroupID == ArcIdentity.uuid("group"))
    state.close(ArcIdentity.uuid("middle"))
    check(
        "Arc pinned group close preserves shortcut",
        state.activeSplitGroupID == nil && state.splitGroups?.count == 1)
    state.deleteFolder(ArcIdentity.uuid("folder"))
    check(
        "Arc nested folder deletion retains children",
        state.folders.first { $0.arcID == "nested" }?.parentID == nil && valid(state))
    state.remove(ArcIdentity.uuid("left"))
    state.remove(ArcIdentity.uuid("middle"))
    check(
        "Arc split deletion repairs remaining tab",
        state.splitGroups?.isEmpty == true && state.tab(ArcIdentity.uuid("right"))?.splitGroupID == nil
            && valid(state))
    var broken = documents
    var duplicate = sourceItems.flatMap { [$0.0, $0.1] as [Any] }
    duplicate += ["first", sourceItems[5].1]
    var body = (sidebar["sidebar"] as! [String: Any])["containers"] as! [Any]
    var global = body[1] as! [String: Any]
    global["items"] = duplicate
    body[1] = global
    sidebar["sidebar"] = ["containers": body]
    broken["StorableSidebar.json"] = try json(sidebar)
    check(
        "Arc importer rejects duplicate source IDs",
        (try? ArcConfigurationImporter.decode(documents: broken)) == nil)
    state.arcImport?.rawDocuments = broken
    check("Stored duplicate source IDs fail verification safely", (try? ArcConfigurationVerifier.verify(state)) == nil)
    check(
        "JSON native numeric canonicalization",
        JSONValue.number(1.0) == .integer(1) && JSONValue.number(1.5) != .integer(1))
}

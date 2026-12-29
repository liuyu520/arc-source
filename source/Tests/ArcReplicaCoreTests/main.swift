import ArcCheckSupport
import ArcReplicaCore
import Foundation

consumeCrashProbe()

let recorder = CheckRecorder()
func check(_ name: String, _ condition: @autoclosure () -> Bool) {
    recorder.record(name, passed: condition())
}
func valid(_ state: BrowserState) -> Bool { (try? state.validate()) != nil }
let now = Date(timeIntervalSince1970: 1_800_000_000)
let url = URL(string: "https://example.com/start")!

check("Empty input", InputResolver.resolve("   ") == nil)
check(
    "HTTPS default", InputResolver.resolve("example.com/path")?.absoluteString == "https://example.com/path")
check("Localhost HTTP", InputResolver.resolve("localhost:8100/one")?.scheme == "http")
check("IPv4 HTTP", InputResolver.resolve("127.0.0.1:8100")?.host == "127.0.0.1")
for (input, expected) in [
    ("192.0.2.10:8080/app", "192.0.2.10:8080"),
    ("http://guest:demo@192.0.2.10:9090/app?q=1#part", "192.0.2.10:9090"),
    ("https://[2001:db8::1]:8443/app", "[2001:db8::1]:8443"),
    ("http://[::ffff:192.0.2.10]:8080/", "[::ffff:192.0.2.10]:8080"),
    ("https://192.0.2.10:443/", "192.0.2.10:443"),
    ("https://192.0.2.10/", "192.0.2.10"),
    ("https://192.0.2.10.example.test:8443/", "192.0.2.10.example.test"),
    ("localhost:8100/one", "localhost"),
] {
    check("Compact address for \(input)", InputResolver.resolve(input)?.displayHost == expected)
}
check("A blank page has no display host", InputResolver.resolve("about:blank")?.displayHost == nil)
check(
    "Search Unicode encoded",
    URLComponents(url: InputResolver.resolve("Swift 中文 & WebKit")!, resolvingAgainstBaseURL: false)?
        .queryItems?.first?.value == "Swift 中文 & WebKit")
check("Reject JS scheme", InputResolver.resolve("javascript:alert(1)") == nil)
check("Reject data scheme", InputResolver.resolve("data:text/html,test") == nil)
check("Local file URI supported", InputResolver.resolve("file:///tmp/document.html")?.isFileURL == true)
check("Remote file host rejected", InputResolver.resolve("file://remote.example/document.html") == nil)
check("Reject hostless HTTP URL", InputResolver.resolve("https://") == nil)
check(
    "arc scheme stays a navigation",
    InputResolver.resolve("arc://password-manager/passwords?q=github")?.absoluteString
        == "arc://password-manager/passwords?q=github")
check("arc extensions page resolves", InputResolver.resolve("arc://extensions/")?.host == "extensions")
check(
    "Unknown arc page stays local instead of becoming a search",
    InputResolver.parse("arc://nowhere/") != nil
        && InputResolver.resolve("arc://nowhere/")?.absoluteString == "arc://nowhere/")
check(
    "arc password query is read",
    ArcInternalScheme.destination(for: URL(string: "arc://password-manager/passwords?q=github")!)
        == .passwords(query: "github"))
check(
    "arc password page without query",
    ArcInternalScheme.destination(for: URL(string: "arc://password-manager/passwords")!)
        == .passwords(query: nil))
check(
    "arc page addresses round-trip",
    ArcInternalScheme.allDestinations.allSatisfy {
        ArcInternalScheme.destination(for: URL(string: ArcInternalScheme.address(for: $0))!) == $0
    })
check(
    "http addresses are not internal",
    ArcInternalScheme.destination(for: url) == nil && !ArcInternalScheme.isInternal(url))

var state = BrowserState.fresh()
let home = state.currentSpaceID
let work = state.spaces[1].id
let favorite = state.open(url, now: now)
state.setLocation(favorite, .favorite)
state.switchSpace(work)
check("Favorites shared in same Profile", state.visibleTabs.contains { $0.id == favorite })
state.setLocation(favorite, .pinned)
check(
    "Unfavoriting places shortcut in current Space",
    state.tab(favorite)?.spaceID == work && state.visibleTabs.contains { $0.id == favorite })
state.setLocation(favorite, .favorite)
let alternateProfile = state.addProfile(name: "Isolated")
let isolatedSpace = state.addSpace(title: "Isolated", profileID: alternateProfile)
check("Favorites hidden from different Profile", !state.visibleTabs.contains { $0.id == favorite })
state.archiveAfterHours = 168
state.switchSpace(home)
check("Archive timing isolated per Profile", state.archiveAfterHours == 12)
state.archiveAfterHours = 24
check(
    "An explicit archive interval wins over the Default profile",
    state.archiveAfterHours(for: alternateProfile) == 168)
state.setArchiveAfterHours(nil, for: alternateProfile)
check(
    "A profile can return to the Default archive interval",
    state.archiveAfterHours(for: alternateProfile) == 24)
state.switchSpace(work)
check("Spaces sharing a Profile share its archive setting", state.archiveAfterHours == 24)
state.switchSpace(home)
let boundary = state.open(url, now: now.addingTimeInterval(-24 * 3600))
state.select(favorite, now: now)
state.autoArchive(now: now.addingTimeInterval(-1))
check("24 hour auto archive waits the full interval", state.tab(boundary) != nil)
state.autoArchive(now: now)
check(
    "24 hour auto archive marks the due tab as automatic",
    state.archive.first?.tab.id == boundary && state.archive.first?.automatic == true)
state.archiveAfterHours = 12
let pinned = state.open(url, now: now)
state.setLocation(pinned, .pinned)
state.navigate(pinned, to: "https://example.com/elsewhere", now: now)
state.renameTab(pinned, title: "My Pin")
state.navigate(pinned, to: "https://example.com/elsewhere", title: "Page title", now: now)
check("Custom title survives page navigation", state.tab(pinned)?.title == "My Pin")
state.close(pinned, now: now)
check("Pinned close retains shortcut", state.tab(pinned) != nil && state.tab(pinned)?.suspended == true)
check("Pinned close returns to saved URL", state.tab(pinned)?.url == url.absoluteString)
check("Pinned close never archives", !state.archive.contains { $0.tab.id == pinned })
let old = state.open(url, now: now.addingTimeInterval(-13 * 3600))
let active = state.open(url, now: now.addingTimeInterval(-13 * 3600))
let second = state.open(url, now: now.addingTimeInterval(-13 * 3600))
state.select(active, now: now.addingTimeInterval(-13 * 3600))
state.split(with: second)
state.autoArchive(now: now)
check("Inactive Today archived", state.tab(old) == nil && state.archive.contains { $0.tab.id == old })
check("Active tab protected", state.tab(active) != nil)
check("Split tab protected", state.tab(second) != nil)
check("Pinned and Favorites protected", state.tab(pinned) != nil && state.tab(favorite) != nil)
let archived = state.archive.first!.id
let restored = state.restore(archived, now: now)!
check("Restore creates unique tab ID", restored != old && state.tab(restored) != nil)
check("Restore consumes archive entry", !state.archive.contains { $0.id == archived })
state.archiveAfterHours = 0
let never = state.open(url, now: now.addingTimeInterval(-100_000_000))
state.select(restored, now: now)
state.autoArchive(now: now)
check("Never archive option", state.tab(never) != nil)

let folder = TabFolder(spaceID: home, title: "Research")
state.folders.append(folder)
let emojiIcon = JSONValue.object(["emoji_v2": .string("👩🏽‍💻")])
let symbolIcon = JSONValue.object(["symbol": .string("book")])
state.setIcon(emojiIcon, for: .tab(pinned))
state.setIcon(symbolIcon, for: .folder(folder.id))
state.setIcon(symbolIcon, for: .space(home))
state.setIcon(emojiIcon, for: .tab(never))
state.switchSpace(work)
state.setIcon(emojiIcon, for: .tab(favorite))
let savedIcons = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
check(
    "Pinned and shared Favorite icons survive session encoding",
    savedIcons.tab(pinned)?.arcIcon == emojiIcon
        && savedIcons.visibleTabs.first { $0.id == favorite }?.arcIcon == emojiIcon)
check(
    "Folder and Space icons survive session encoding",
    savedIcons.folders.first { $0.id == folder.id }?.arcIcon == symbolIcon
        && savedIcons.spaces.first { $0.id == home }?.arcIcon == symbolIcon)
check("Today tabs ignore stale icon edits", savedIcons.tab(never)?.arcIcon == nil)
state.setIcon(nil, for: .tab(pinned))
check(
    "Resetting a pinned icon retains its URL and title",
    state.tab(pinned)?.arcIcon == nil && state.tab(pinned)?.pinnedURL == url.absoluteString
        && state.tab(pinned)?.customTitle == "My Pin")
state.switchSpace(home)
state.move(restored, to: home, folderID: folder.id)
check(
    "Folder move pins Today tab",
    state.tab(restored)?.location == .pinned && state.tab(restored)?.folderID == folder.id)
state.move(restored, to: isolatedSpace)
check(
    "Cross Profile move updates identity",
    state.tab(restored)?.profileID == alternateProfile && state.tab(restored)?.folderID == nil)
state.deleteFolder(folder.id)
check("Folder delete invariant", valid(state))
state.switchSpace(home)
state.routingRules = [
    RoutingRule(hostSuffix: "example.com", spaceID: work),
    RoutingRule(hostSuffix: "docs.example.com", spaceID: isolatedSpace),
]
state.open(URL(string: "https://docs.example.com/a")!, route: true, now: now)
check("Longest routing suffix wins", state.currentSpaceID == isolatedSpace)
state.switchSpace(home)
state.open(URL(string: "https://notexample.com")!, route: true)
check("Routing host boundary", state.currentSpaceID == home)
state.open(URL(string: "https://www.example.com")!, route: true)
check("Routing subdomain", state.currentSpaceID == work)
state.routingRules.append(RoutingRule(hostSuffix: "little.example", spaceID: home, opensInLittleArc: true))
check(
    "Little Arc rule does not switch Space",
    state.routedOpen(for: URL(string: "https://little.example")!) == .littleArc
        && state.routedOpen(for: URL(string: "https://docs.example.com/a")!) == .space(isolatedSpace))
let legacyRule = try JSONDecoder().decode(
    RoutingRule.self,
    from: Data(
        #"{"id":"00000000-0000-0000-0000-000000000001","hostSuffix":"legacy.example","spaceID":"00000000-0000-0000-0000-000000000002"}"#
            .utf8))
check("Older routing rule still decodes", legacyRule.opensInLittleArc == nil)
let workTab = state.selectedTab!.id
state.deleteSpace(work)
check("Space delete repairs state", valid(state) && !state.spaces.contains { $0.id == work })
check("Deleted Space Today archived", state.archive.contains { $0.tab.id == workTab })
let movedRestore = state.restore(state.archive.first { $0.tab.id == workTab }!.id)!
check(
    "Restore from deleted Space uses current Profile",
    state.tab(movedRestore)?.spaceID == state.currentSpaceID && valid(state))
state.navigate(movedRestore, to: "https://example.com/history", title: "History", now: now)
check(
    "History is Profile scoped",
    state.history.contains {
        $0.url == "https://example.com/history" && $0.profileID == state.tab(movedRestore)?.profileID
    })

let temp = FileManager.default.temporaryDirectory.appendingPathComponent("arc-replica-core-\(UUID())")
try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: temp) }
let repository = StateRepository(file: temp.appendingPathComponent("session.json"))
let snapshot = try repository.saveSnapshot(state, reason: "before-check")
let secondSnapshot = try repository.saveSnapshot(state, reason: "before-check")
let snapshotState = try StateRepository(file: snapshot).load()
check("Snapshot preserves full state", snapshotState == state)
check("Snapshot names do not overwrite each other", snapshot != secondSnapshot)
check(
    "Snapshot remains in backup directory",
    snapshot.deletingLastPathComponent()
        == repository.file.deletingLastPathComponent().appendingPathComponent("Backups"))
let snapshotPermissions =
    try FileManager.default.attributesOfItem(atPath: snapshot.path)[.posixPermissions] as? Int
check("Snapshot permissions protect private data", snapshotPermissions == 0o600)
var rejectedSnapshotPath = false
do { _ = try repository.saveSnapshot(state, reason: "../outside") } catch { rejectedSnapshotPath = true }
check("Snapshot reason cannot escape backup directory", rejectedSnapshotPath)
try repository.save(state)
let roundTrip = try repository.load()
check("JSON round trip preserves full state", roundTrip == state)
var changed = state
changed.sidebarVisible.toggle()
try repository.save(changed)
try Data("broken JSON".utf8).write(to: repository.file)
let recovered = try repository.load()
check("Corrupt primary recovers backup", recovered == state && repository.recoveredFromBackup)
var future = state
future.schemaVersion = 99
for (shape, data) in [
    ("header", Data("{\"schemaVersion\":99}".utf8)), ("full", try JSONEncoder().encode(future)),
] {
    try data.write(to: repository.file)
    var rejectedFuture = false
    do { _ = try repository.load() } catch StateError.unsupportedVersion(99) { rejectedFuture = true }
    check("Future schema not replaced by old backup (\(shape))", rejectedFuture)
    var rejectedSave = false
    do { try repository.save(state) } catch StateError.unsupportedVersion(99) { rejectedSave = true }
    let retained = try Data(contentsOf: repository.file)
    check("Future schema not overwritten (\(shape))", rejectedSave && retained == data)
}
try Data("broken".utf8).write(to: repository.file)
try Data("broken".utf8).write(to: repository.backup)
var rejectedCorruption = false
do { _ = try repository.load() } catch { rejectedCorruption = true }
check("Double corruption reports failure", rejectedCorruption)

// Deterministic state-machine walk, mixing mutations that commonly leave dangling references.
var rng: UInt64 = 0xc0ffee
func random(_ upper: Int) -> Int {
    rng = rng &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Int((rng >> 32) % UInt64(max(upper, 1)))
}
var walk = BrowserState.fresh()
var invariantPass = true
for step in 0..<3000 {
    switch random(11) {
    case 0: walk.open(url)
    case 1: if !walk.tabs.isEmpty { walk.close(walk.tabs[random(walk.tabs.count)].id) }
    case 2:
        if !walk.tabs.isEmpty {
            walk.setLocation(walk.tabs[random(walk.tabs.count)].id, TabLocation.allCases[random(3)])
        }
    case 3: walk.switchSpace(walk.spaces[random(walk.spaces.count)].id)
    case 4:
        if !walk.tabs.isEmpty {
            walk.move(walk.tabs[random(walk.tabs.count)].id, to: walk.spaces[random(walk.spaces.count)].id)
        }
    case 5: if !walk.archive.isEmpty { walk.restore(walk.archive[random(walk.archive.count)].id) }
    case 6: if walk.spaces.count < 5 { walk.addSpace(title: "Space \(step)") }
    case 7: walk.deleteSpace(walk.spaces[random(walk.spaces.count)].id)
    case 8: if !walk.visibleTabs.isEmpty { walk.select(walk.visibleTabs[random(walk.visibleTabs.count)].id) }
    case 9:
        if !walk.visibleTabs.isEmpty { walk.split(with: walk.visibleTabs[random(walk.visibleTabs.count)].id) }
    default:
        if walk.tabs.count > 1 {
            walk.reorder(walk.tabs[random(walk.tabs.count)].id, before: walk.tabs[random(walk.tabs.count)].id)
        }
    }
    if !valid(walk) {
        invariantPass = false
        break
    }
}
check("3000 mutation state-machine invariants", invariantPass)
try runCrashLogChecks()
try runArcImportChecks()
try runArcFollowChecks()
try runPresentationChecks()
try runIndexChecks()
try runDownloadChecks()
try runMuteChecks()
try runMarkdownLinkChecks()
runTextConversionChecks()
try runHistoryChecks()
try runSpaceCookieChecks()
try runFeatureGapChecks()
try runFolderCommandChecks()
try runStaticCacheChecks()
try await runCredentialChecks()
try await runFaviconChecks()
try await runOfflineBundleChecks()
try runTypeTravelChecks()
try runCloudSyncChecks()
try await runPersistenceChecks()
let detailed = ArcVerificationCheck(
    name: "Sample", passed: false, expected: "one", observed: "two", error: "mismatch")
let detailedObject = try JSONSerialization.jsonObject(with: JSONEncoder().encode(detailed)) as? [String: Any]
let bareObject =
    try JSONSerialization.jsonObject(
        with: JSONEncoder().encode(ArcVerificationCheck(name: "Bare", passed: true))) as? [String: Any]
check(
    "Failed checks can carry expected, observed and error without null placeholders",
    detailedObject?["name"] as? String == "Sample" && detailedObject?["passed"] as? Bool == false
        && detailedObject?["expected"] as? String == "one" && detailedObject?["observed"] as? String == "two"
        && detailedObject?["error"] as? String == "mismatch" && detailedObject?.count == 5)
check(
    "Passing checks keep the original name and passed fields",
    bareObject?.count == 2 && bareObject?["name"] as? String == "Bare"
        && bareObject?["passed"] as? Bool == true)
let data = try recorder.jsonData()
print(String(decoding: data, as: UTF8.self))
exit(recorder.failed == 0 ? 0 : 1)

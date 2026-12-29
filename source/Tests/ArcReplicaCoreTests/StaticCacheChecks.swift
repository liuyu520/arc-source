import ArcReplicaCore
import Foundation

func runStaticCacheChecks() throws {
    let normalized = StaticResourceCacheRule(urlPrefix: " HTTPS://ChatGPT.com/cdn/assets#x ")
    check(
        "A static cache rule normalizes its prefix",
        normalized?.urlPrefix == "https://chatgpt.com/cdn/assets")
    let hostless = StaticResourceCacheRule(urlPrefix: "cdn/assets")
    let local = StaticResourceCacheRule(urlPrefix: "file:///tmp/a")
    let empty = StaticResourceCacheRule(urlPrefix: "")
    check(
        "A static cache rule rejects addresses without an http(s) host",
        hostless == nil && local == nil && empty == nil)
    let zero = StaticResourceCacheRule(urlPrefix: "https://a.com/", maxAgeDays: 0)
    let huge = StaticResourceCacheRule(urlPrefix: "https://a.com/", maxAgeDays: 3651)
    let defaults = StaticResourceCacheRule(urlPrefix: "https://a.com/")
    check(
        "A static cache rule keeps its validity inside 1...3650 days",
        zero == nil && huge == nil && defaults?.maxAge == 30 * 86_400)

    let broad = StaticResourceCacheRule(urlPrefix: "https://chatgpt.com/cdn/assets/", maxAgeDays: 1)!
    let narrow = StaticResourceCacheRule(urlPrefix: "https://chatgpt.com/cdn/assets/startup-v2/", maxAgeDays: 7)!
    let rules = [broad, narrow]
    let example = URL(string: "https://chatgpt.com/cdn/assets/startup-v2/optimized/assets/418851.f2475cf3c9.js")!
    let sibling = URL(string: "https://chatgpt.com/cdn/assets/other.js")!
    let lookalike = URL(string: "https://chatgpt.com/cdn/assetsx/a.js")!
    let deceptive = URL(string: "https://evil.com/?u=https://chatgpt.com/cdn/assets/a.js")!
    let privateAPI = URL(string: "https://chatgpt.com/backend/api/conversation")!
    check(
        "The longest matching prefix wins",
        rules.staticResourceCacheRule(for: example) == narrow
            && rules.staticResourceCacheRule(for: sibling) == broad)
    check(
        "A prefix only matches the start of the address",
        rules.staticResourceCacheRule(for: lookalike) == nil
            && rules.staticResourceCacheRule(for: deceptive) == nil
            && rules.staticResourceCacheRule(for: privateAPI) == nil)

    let encoded = try JSONEncoder().encode(narrow)
    let decoded = try JSONDecoder().decode(StaticResourceCacheRule.self, from: encoded)
    check("A static cache rule round-trips through JSON", decoded == narrow)
    let legacyRule = try JSONDecoder().decode(
        StaticResourceCacheRule.self,
        from: Data(#"{"urlPrefix":"https://chatgpt.com/cdn/assets/"}"#.utf8))
    check(
        "A rule saved before the validity field decodes with the default",
        legacyRule.maxAgeDays == StaticResourceCacheRule.defaultMaxAgeDays)
    let malformed = try? JSONDecoder().decode(
        StaticResourceCacheRule.self, from: Data(#"{"urlPrefix":"nope"}"#.utf8))
    check("A malformed rule is rejected instead of loaded", malformed == nil)

    var state = BrowserState.fresh()
    state.staticResourceCacheRules = [broad, broad]
    check("Duplicate static cache prefixes fail validation", !valid(state))
    state.staticResourceCacheRules = [broad, narrow]
    check("Distinct static cache prefixes validate", valid(state))
    let restored = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    check("Static cache rules survive the session file", restored.staticResourceCacheRules == [broad, narrow])
    let earlier = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(BrowserState.fresh()))
    check("A session from before the feature still decodes", earlier.staticResourceCacheRules == nil)

    // The store keeps a response across instances, honours the validity and evicts by capacity.
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("static-cache-checks-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let origin = Date(timeIntervalSince1970: 1_800_000_000)
    let store = try StaticResourceStore(directory: directory, capacityBytes: 1 << 20)
    let body = Data("window.__chunk = 1; /* \(String(repeating: "x", count: 5000)) */".utf8)
    try store.save(
        url: example, status: 200, headers: ["Content-Type": "application/javascript", "Content-Encoding": "br"],
        data: body, now: origin)
    let served = store.record(for: example, maxAge: narrow.maxAge, now: origin.addingTimeInterval(60))
    check(
        "A saved response is served back with its status and headers",
        served?.data == body && served?.status == 200 && served?.headers["Content-Type"] == "application/javascript")
    let expired = origin.addingTimeInterval(narrow.maxAge + 1)
    check(
        "A response past its validity is a miss and is removed",
        store.record(for: example, maxAge: narrow.maxAge, now: expired) == nil
            && !store.hasFreshEntry(for: example, maxAge: narrow.maxAge, now: origin) && store.count == 0)

    for (status, data) in [(404, body), (500, body), (204, Data()), (206, body), (200, Data())] {
        try store.save(url: example, status: status, headers: [:], data: data, now: origin)
    }
    check("Failed, empty and partial responses are not stored", store.count == 0)

    try store.save(url: example, status: 200, headers: ["Content-Type": "application/javascript"], data: body, now: origin)
    store.flush()
    let reopened = try StaticResourceStore(directory: directory, capacityBytes: 1 << 20)
    check(
        "A reopened store serves what the previous one saved",
        reopened.record(for: example, maxAge: broad.maxAge, now: origin)?.data == body)
    let key = StaticResourceCacheKey.fileName(for: example)
    check(
        "Cache keys are stable file names",
        key == StaticResourceCacheKey.fileName(for: example) && !key.contains("/")
            && key != StaticResourceCacheKey.fileName(for: sibling))

    // Three 700 KB entries do not fit a 1.5 MB capacity. `second` is the least recently used,
    // so it leaves and the other two stay.
    try reopened.removeAll()
    let roomy = try StaticResourceStore(directory: directory, capacityBytes: 1_500_000)
    let big = Data(repeating: 7, count: 700_000)
    let first = URL(string: "https://chatgpt.com/cdn/assets/first.js")!
    let second = URL(string: "https://chatgpt.com/cdn/assets/second.js")!
    let third = URL(string: "https://chatgpt.com/cdn/assets/third.js")!
    try roomy.save(url: first, status: 200, headers: [:], data: big, now: origin.addingTimeInterval(10))
    try roomy.save(url: second, status: 200, headers: [:], data: big, now: origin.addingTimeInterval(5))
    _ = roomy.record(for: first, maxAge: broad.maxAge, now: origin.addingTimeInterval(20))
    try roomy.save(url: third, status: 200, headers: [:], data: big, now: origin.addingTimeInterval(30))
    let later = origin.addingTimeInterval(40)
    check(
        "The store evicts the least recently used entry above its capacity",
        roomy.byteCount == 1_400_000
            && roomy.record(for: second, maxAge: broad.maxAge, now: later) == nil
            && roomy.record(for: first, maxAge: broad.maxAge, now: later)?.data == big
            && roomy.record(for: third, maxAge: broad.maxAge, now: later)?.data == big)
    try roomy.removeAll()
    check("Clearing the store removes every entry", roomy.count == 0 && roomy.byteCount == 0)
}

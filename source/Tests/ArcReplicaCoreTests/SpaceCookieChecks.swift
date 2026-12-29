import ArcReplicaCore
import Foundation

func runSpaceCookieChecks() throws {
    let defaults = ["http://123.57.78.161", "https://chatgpt.com"]
    let fresh = BrowserProfile(name: "Fresh")
    let freshSites = fresh.effectiveSpaceCookieSites
    let defaultIP = freshSites.first { $0.address == "http://123.57.78.161" }
    let defaultChat = freshSites.first { $0.address == "https://chatgpt.com" }

    check("nil list uses exact defaults", fresh.spaceCookieSites == nil && freshSites.map(\.address) == defaults)
    check(
        "default IP ignores port path query and keeps scheme",
        defaultIP?.matches(URL(string: "http://123.57.78.161:8080/a?b=1")!) == true
            && defaultIP?.matches(URL(string: "https://123.57.78.161/")!) == false
    )
    check(
        "default IP rejects host lookalikes",
        defaultIP?.matches(URL(string: "http://123.57.78.162/")!) == false
            && defaultIP?.matches(URL(string: "http://123.57.78.161.example.com/")!) == false
    )
    check(
        "default ChatGPT is exact and ignores port path query",
        defaultChat?.matches(URL(string: "https://chatgpt.com:443/c?x=1")!) == true
            && defaultChat?.matches(URL(string: "https://www.chatgpt.com/")!) == false
    )

    check("invalid scheme rejected", SpaceCookieSite("ftp://chatgpt.com") == nil && SpaceCookieSite("https://") == nil)
    check("bare host becomes https", SpaceCookieSite("ChatGPT.com")?.address == "https://chatgpt.com")
    check(
        "case and trailing dot canonicalize",
        SpaceCookieSite("HTTPS://ChatGPT.com./path?q=1")?.address == "https://chatgpt.com"
    )
    check(
        "port path query dropped",
        SpaceCookieSite("http://123.57.78.161:9090/admin?x=1")?.address == "http://123.57.78.161"
    )

    let exact = SpaceCookieSite("https://chatgpt.com")
    check(
        "exact match accepts case and trailing dot only",
        exact?.matches(URL(string: "https://ChatGPT.com./docs?q=1")!) == true
            && exact?.matches(URL(string: "http://chatgpt.com/")!) == false
    )
    check(
        "exact match rejects hostname lookalikes",
        exact?.matches(URL(string: "https://notchatgpt.com/")!) == false
            && exact?.matches(URL(string: "https://chatgpt.com.evil.com/")!) == false
    )

    let wide = SpaceCookieSite("https://chatgpt.com", includesSubdomains: true)
    check(
        "subdomains use a dot boundary and an exact scheme",
        wide?.matches(URL(string: "https://a.b.chatgpt.com/x?y=1")!) == true
            && wide?.matches(URL(string: "https://chatgpt.com")!) == true
            && wide?.matches(URL(string: "http://a.chatgpt.com")!) == false
            && wide?.matches(URL(string: "https://notchatgpt.com")!) == false
            && wide?.matches(URL(string: "https://chatgpt.com.evil.com")!) == false
    )

    let missing = try JSONDecoder().decode(BrowserProfile.self, from: Data(#"{"id":"BC457CEC-A80F-4B89-B0DA-1F805C3E488F","name":"Plain"}"#.utf8))
    let missingAgain = try JSONDecoder().decode(BrowserProfile.self, from: try JSONEncoder().encode(missing))
    check(
        "missing key stays nil and uses defaults",
        missing.spaceCookieSites == nil && missing.effectiveSpaceCookieSites.map(\.address) == defaults
    )
    check(
        "missing key roundtrip does not persist defaults",
        missingAgain.spaceCookieSites == nil && missingAgain.effectiveSpaceCookieSites.map(\.address) == defaults
    )

    var cleared = BrowserProfile(name: "Cleared")
    cleared.spaceCookieSites = []
    let clearedData = try JSONEncoder().encode(cleared)
    let clearedList = ((try JSONSerialization.jsonObject(with: clearedData)) as? [String: Any])?["spaceCookieSites"] as? [Any]
    let clearedAgain = try JSONDecoder().decode(BrowserProfile.self, from: clearedData)
    check(
        "cleared roundtrip stays empty",
        clearedList?.isEmpty == true
            && clearedAgain.spaceCookieSites?.isEmpty == true
            && clearedAgain.effectiveSpaceCookieSites.isEmpty
    )

    var custom = BrowserProfile(name: "Custom")
    custom.spaceCookieSites = [
        SpaceCookieSite("HTTPS://Example.com./docs?x=1", includesSubdomains: true),
        SpaceCookieSite("http://10.1.2.3:90/admin?q=1"),
    ].compactMap { $0 }
    let customAgain = try JSONDecoder().decode(BrowserProfile.self, from: try JSONEncoder().encode(custom))
    let customSites = customAgain.effectiveSpaceCookieSites
    check(
        "custom roundtrip keeps canonical sites",
        customAgain.spaceCookieSites?.map(\.address) == ["https://example.com", "http://10.1.2.3"]
    )
    check(
        "custom roundtrip keeps subdomain and scheme rules",
        customSites.first?.matches(URL(string: "https://a.example.com/z")!) == true
            && customSites.first?.matches(URL(string: "https://notexample.com")!) == false
            && customSites.last?.matches(URL(string: "https://10.1.2.3/admin")!) == false
    )

    var alpha = BrowserProfile(name: "Alpha")
    var beta = BrowserProfile(name: "Beta")
    alpha.spaceCookieSites = []
    beta.spaceCookieSites = [SpaceCookieSite("https://beta.test")].compactMap { $0 }
    alpha.spaceCookieSites = [SpaceCookieSite("https://alpha.test")].compactMap { $0 }
    check(
        "profiles stay independent",
        alpha.effectiveSpaceCookieSites.map(\.address) == ["https://alpha.test"]
            && beta.effectiveSpaceCookieSites.map(\.address) == ["https://beta.test"]
            && BrowserProfile(name: "Gamma").spaceCookieSites == nil
            && BrowserProfile(name: "Gamma").effectiveSpaceCookieSites.map(\.address) == defaults
    )

    let imported = BrowserState.fresh()
    var local = imported
    local.profiles[0].spaceCookieSites = customSites
    let retained = try ArcConfigurationPolicy.prepareImport(imported, preserving: local)
    check("Reimport preserves the local Profile's Space cookie rules",
        retained.defaultProfile.spaceCookieSites == customSites && valid(retained))
    local.profiles[0].spaceCookieSites = [SpaceCookieSite("example.com")!,
        SpaceCookieSite("https://example.com:8443/path", includesSubdomains: true)!]
    check("A host cannot be added twice with different paths or subdomain options", !valid(local))
    check("IP rules never match a hostname ending in the IP address",
        SpaceCookieSite("http://127.0.0.1", includesSubdomains: true)?
            .matches(URL(string: "http://a.127.0.0.1")!) == false)
}

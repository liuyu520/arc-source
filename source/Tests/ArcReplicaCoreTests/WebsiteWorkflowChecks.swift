import ArcReplicaCore
import Foundation

func checkWorkflowRules() throws {
    let key = "https://work.example.test/index?corpId=a&t=1#/search"
    var rule = WebsiteFillRule(field: "keyword", text: "{{input}}")
    var profile = BrowserProfile(name: "Fixture")
    check("Legacy braces stay literal", !rule.requiresManualRun && rule.prepared(at: key) == rule)
    rule.steps[0].useVariables = true
    check("Input variables cannot run unattended", rule.prepared(at: key)?.onVisit == false)
    rule.steps[0].useVariables = nil
    rule.scope = .parameters
    rule.ignoredParameters = ["t"]
    let dynamic = key.replacingOccurrences(of: "t=1", with: "t=2")
    check("Only the chosen query key may change", rule.matches(dynamic, savedAt: key)
        && !rule.matches(dynamic.replacingOccurrences(of: "corpId=a", with: "corpId=b"), savedAt: key)
        && !rule.matches(dynamic + "2", savedAt: key)
        && !rule.matches(dynamic.replacingOccurrences(of: "work.", with: "other."), savedAt: key))
    rule.ignoredParameters = ["corpId"]
    check("Protected query keys cannot be ignored", rule.prepared(at: key) == nil)
    rule.ignoredParameters = ["t"]
    let another = key.replacingOccurrences(of: "t=1", with: "t=3")
    profile.websiteFillRules = [key: rule, another: rule]
    check("Ambiguity fails closed, exact addresses win", profile.websiteRuleKey(dynamic) == nil && profile.websiteRuleKey(key) == key)
    rule.scope = .prefix
    rule.ignoredParameters = nil
    check("Prefix honors path boundaries and ports", rule.matches("https://a.test/a/b", savedAt: "https://a.test/a")
        && !rule.matches("https://a.test/abc", savedAt: "https://a.test/a")
        && !rule.matches("https://a.test:81/a", savedAt: "https://a.test/a"))
    rule.scope = .route
    rule.ignoredParameters = ["t"]
    check("Route ignores selected fragment keys but keeps tenant", rule.matches(key + "?t=3", savedAt: key + "?t=2")
        && !rule.matches(key + "?corpId=3", savedAt: key + "?corpId=2"))
    profile.websiteFillRules = nil
    check("First save is version-free", profile.replaceWebsiteRule(at: key, expected: nil, with: rule)
        && profile.websiteRuleVersions == nil)
    let old = rule
    rule.name = "Revision"
    check("Replacement keeps the previous version and protects stale editors",
          profile.replaceWebsiteRule(at: key, expected: old, with: rule)
          && !profile.replaceWebsiteRule(at: key, expected: old, with: nil)
          && profile.websiteRuleVersions?.first?.rule == old)
    check("Deleting and restoring round-trip the complete workflow",
          profile.replaceWebsiteRule(at: key, expected: rule, with: nil)
          && profile.websiteFillRules == [:] && profile.websiteRuleVersions?.first?.rule == rule
          && profile.replaceWebsiteRule(at: key, expected: nil, with: rule))
    let saved = try JSONDecoder().decode(BrowserProfile.self, from: JSONEncoder().encode(profile))
    check("Workflow revisions survive restart", saved == profile)
}

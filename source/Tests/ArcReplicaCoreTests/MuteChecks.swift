import ArcReplicaCore
import Foundation

func runMuteChecks() throws {
    var state = BrowserState.fresh()
    let url = URL(string: "https://mute.example.test/audio")!
    let id = state.open(url)
    check("A new tab starts unmuted", state.tabs.first { $0.id == id }?.isMuted == false)

    state.setMuted(true, for: id)
    check("Muting a tab records the preference", state.tabs.first { $0.id == id }?.muted == true)
    check("A muted tab reports isMuted", state.tabs.first { $0.id == id }?.isMuted == true)

    state.setMuted(false, for: id)
    check(
        "Unmuting clears the stored flag instead of writing false",
        state.tabs.first { $0.id == id }?.muted == nil)

    state.setMuted(true, for: id)
    let encoded = try JSONEncoder().encode(state)
    let decoded = try JSONDecoder().decode(BrowserState.self, from: encoded)
    check("Mute survives a session round trip", decoded.tabs.first { $0.id == id }?.isMuted == true)

    var legacy = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
    var tabs = legacy["tabs"] as! [[String: Any]]
    if let i = tabs.firstIndex(where: { $0["id"] as? String == id.uuidString }) {
        tabs[i].removeValue(forKey: "muted")
    }
    legacy["tabs"] = tabs
    let old = try JSONDecoder().decode(
        BrowserState.self, from: try JSONSerialization.data(withJSONObject: legacy))
    check(
        "Sessions saved before mute support load as unmuted", old.tabs.first { $0.id == id }?.isMuted == false
    )

    state.setMuted(true, for: UUID())
    check("Muting an unknown tab changes nothing", valid(state))
}

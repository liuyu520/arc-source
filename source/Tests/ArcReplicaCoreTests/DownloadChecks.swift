import ArcReplicaCore
import Foundation

func runDownloadChecks() throws {
    var state = BrowserState.fresh()
    var record = DownloadRecord(
        profileID: state.currentSpace.profileID, sourceURL: "https://fixture.example.test/file")
    record.status = .paused
    record.resumeData = Data([1, 2, 3, 4])
    record.receivedBytes = 1024
    state.downloadRecords = [record]
    let recovered = try JSONDecoder().decode(BrowserState.self, from: JSONEncoder().encode(state))
    check("Download state and opaque resume data survive round trip", recovered == state)
    let reimported = try ArcConfigurationPolicy.prepareImport(.fresh(), preserving: recovered)
    check(
        "Workspace reimport preserves independent download metadata",
        reimported.downloadRecords == recovered.downloadRecords && valid(reimported))
    check(
        "Reimport preserves the Profile identity needed by resumable data",
        reimported.profiles.contains { $0.id == record.profileID })
    var legacy = try JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as! [String: Any]
    legacy.removeValue(forKey: "downloadRecords")
    let old = try JSONDecoder().decode(
        BrowserState.self, from: JSONSerialization.data(withJSONObject: legacy))
    check("Legacy sessions load without a downloads field", old.downloadRecords == nil && valid(old))
    state.downloadRecords = [record, record]
    check("Duplicate transfer identities are rejected", !valid(state))
    record.profileID = UUID()
    state.downloadRecords = [record]
    check("Transfers cannot reference a missing Profile", !valid(state))
}

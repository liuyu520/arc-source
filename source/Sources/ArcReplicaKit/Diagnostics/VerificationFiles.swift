import ArcReplicaCore
import Foundation

enum VerificationFiles {
    static func write(_ checks: [ArcVerificationCheck], to output: URL, probe: [String: Any]? = nil) throws {
        let report = ArcVerificationReport(checks: checks)
        guard let probe else {
            try report.write(to: output)
            return
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let encoded = try encoder.encode(report)
        var object = (try JSONSerialization.jsonObject(with: encoded) as? [String: Any]) ?? [:]
        object["probe"] = probe
        let merged = try JSONSerialization.data(
            withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        try merged.write(to: output)
    }
}

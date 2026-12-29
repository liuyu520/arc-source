import ArcReplicaCore
import Foundation

let args = CommandLine.arguments
func argument(_ name: String) -> String? {
    args.firstIndex(of: name).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil }
}
do {
    let directory =
        argument("--source").map { URL(fileURLWithPath: $0) } ?? ArcConfigurationImporter.defaultDirectory
    if argument("--source") == nil, ArcSourceLocator.isArchivedSource(directory) {
        fputs("Reading the offline archive at \(directory.path); the live Arc folder is gone.\n", stderr)
    }
    let result = try ArcConfigurationImporter.read(from: directory)
    let verification = try ArcConfigurationVerifier.verify(result.state)
    if let output = argument("--state-output") {
        try StateRepository(file: URL(fileURLWithPath: output)).save(result.state)
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    struct Output: Encodable {
        var imported: ArcImportReport
        var verification: ArcVerificationReport
    }
    print(
        String(
            decoding: try encoder.encode(Output(imported: result.report, verification: verification)),
            as: UTF8.self))
    if verification.failed > 0 { exit(1) }
} catch {
    fputs("Arc configuration import failed: \(error.localizedDescription)\n", stderr)
    exit(1)
}

import Foundation

extension ArcConfigurationImporter {
    public static func readVerifiedState(from directory: URL = defaultDirectory) async throws -> BrowserState
    {
        try await ArcConfigurationReader.shared.readVerifiedState(from: directory)
    }
}

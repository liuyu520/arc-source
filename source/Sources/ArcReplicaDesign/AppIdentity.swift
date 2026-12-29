import Foundation

/// UI and Info.plist consume the same metadata. Storage identifiers remain independent of branding.
public struct AppIdentity: Decodable {
    public let displayName: String
    public let bundleIdentifier: String
    public let executableName: String
    public let version: String
    public let build: String
    public let iconName: String
    public let minimumSystemVersion: String
    public let copyright: String

    public static let current: AppIdentity = DesignResources.decode("AppIdentity")
}

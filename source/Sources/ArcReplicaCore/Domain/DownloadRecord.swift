import Foundation

public struct DownloadRecord: Codable, Equatable, Identifiable, Sendable {
    public enum Status: String, Codable, Sendable {
        case running, pausing, paused, interrupted, failed, completed, cancelled
    }
    public var id: UUID
    public var profileID: UUID
    public var isolatedWebsiteSpaceID: UUID?
    public var sourceURL: String?
    public var filename: String
    public var destination: String?
    public var status: Status
    public var receivedBytes: Int64 = 0
    public var expectedBytes: Int64?
    public var resumeData: Data?
    public var error: String?
    public var startedAt: Date
    public var finishedAt: Date?

    public init(id: UUID = UUID(), profileID: UUID, sourceURL: String?, filename: String = "下载") {
        self.id = id
        self.profileID = profileID
        self.sourceURL = sourceURL
        self.filename = filename
        self.status = .running
        self.startedAt = Date()
    }
}

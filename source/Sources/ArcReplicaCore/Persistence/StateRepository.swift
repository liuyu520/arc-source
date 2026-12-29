import CryptoKit
import Foundation

public enum StateError: LocalizedError {
    case invalid(String)
    case unreadable(String)
    case unsupportedVersion(Int)
    public var errorDescription: String? {
        switch self {
        case .invalid(let text), .unreadable(let text): return text
        case .unsupportedVersion(let version): return "此会话来自较新版本（\(version)），已停止保存以保留数据。"
        }
    }
}

public final class StateRepository {
    public let file: URL
    public var backup: URL { file.appendingPathExtension("backup") }
    public private(set) var recoveredFromBackup = false
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private var lastWrittenDigest: SHA256.Digest?
    public init(file: URL) {
        self.file = file
        self.encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.decoder = JSONDecoder()
    }
    /// Snapshots use the same validation, atomic writes and permissions as a regular session.
    @discardableResult public func saveSnapshot(_ state: BrowserState, reason: String) throws -> URL {
        guard !reason.isEmpty, reason.range(of: "^[a-zA-Z0-9-]+$", options: .regularExpression) != nil else {
            throw StateError.invalid("备份原因只能包含字母、数字和连字符。")
        }
        let name = "\(reason)-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString).json"
        let destination = file.deletingLastPathComponent().appendingPathComponent("Backups")
            .appendingPathComponent(name)
        try StateRepository(file: destination).save(state)
        return destination
    }
    public func load() throws -> BrowserState? {
        let fm = FileManager.default
        guard fm.fileExists(atPath: file.path) else { return nil }
        do { return try decode(Data(contentsOf: file)) } catch StateError.unsupportedVersion(let version) {
            throw StateError.unsupportedVersion(version)
        } catch {
            if let state = try? decode(Data(contentsOf: backup)) {
                recoveredFromBackup = true
                return state
            }
            throw StateError.unreadable(
                "会话文件及备份无法读取，已停止保存以保留原始数据：\(file.path)\n\(error.localizedDescription)")
        }
    }
    private func decode(_ data: Data) throws -> BrowserState {
        do { return try decodeSupported(data) } catch {
            // A future schema may lack fields required by the current model.
            try checkVersion(data)
            throw error
        }
    }
    private func decodeSupported(_ data: Data) throws -> BrowserState {
        let state = try decoder.decode(BrowserState.self, from: data)
        try state.validate()
        return state
    }
    private func checkVersion(_ data: Data) throws {
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let version = object["schemaVersion"] as? Int, version != 1
        {
            throw StateError.unsupportedVersion(version)
        }
    }
    public func save(_ state: BrowserState) throws {
        try state.validate()
        let fm = FileManager.default
        try fm.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let existing = try? Data(contentsOf: file) {
            // Recognize our own validated bytes. A replacement, even with identical file
            // metadata, must still pass the full model and future-version checks.
            if lastWrittenDigest.map({ SHA256.hash(data: existing) == $0 }) == true
                || (try? decodeSupported(existing)) != nil
            {
                try existing.write(to: backup, options: .atomic)
            } else {
                try checkVersion(existing)
            }
        }
        let data = try encoder.encode(state)
        try data.write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        if fm.fileExists(atPath: backup.path) {
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.path)
        }
        lastWrittenDigest = SHA256.hash(data: data)
    }
}

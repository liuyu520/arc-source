import CryptoKit
import Darwin
import Foundation
import LocalAuthentication
import Security

// File operations and lastRead share the file lock. Pending uses belong to the usage queue.
public final class CredentialVault: @unchecked Sendable {
    public enum VaultError: LocalizedError {
        case keychain(OSStatus)
        case corrupt(String)
        public var errorDescription: String? {
            switch self {
            case .keychain(let status): return "无法访问密码库密钥（钥匙串错误 \(status)）。"
            case .corrupt(let text): return text
            }
        }
    }

    @usableFromInline static let service = "ArcReplica.Vault"
    private static let current = "master-key-v2"
    private static let magic = Data("ARCV1".utf8)
    public let file: URL
    private let keychainService: String
    private var lastRead: Data?
    private let usageQueue = DispatchQueue(label: "ArcReplica.CredentialUsage", qos: .utility)
    private var pendingUses: [UUID: Date] = [:]
    private var usageWrite: DispatchWorkItem?

    public init(file: URL, keychainService: String = CredentialVault.service) {
        self.file = file
        self.keychainService = keychainService
    }

    private func query(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account,
        ]
    }

    private func existingKey(_ account: String, interactive: Bool = true) throws -> SymmetricKey? {
        var lookup = query(account)
        lookup[kSecReturnData as String] = true
        if !interactive {
            let context = LAContext()
            context.interactionNotAllowed = true
            lookup[kSecUseAuthenticationContext as String] = context
        }
        var out: CFTypeRef?
        var status = SecItemCopyMatching(lookup as CFDictionary, &out)
        // A just-launched app can race the login keychain becoming available. Retry briefly
        // instead of surfacing a first-run failure the user would only fix by rerunning.
        var waited: UInt32 = 0
        while status == errSecNotAvailable || status == errSecInteractionNotAllowed,
            waited < Self.keychainRetryLimit, interactive
        {
            usleep(200_000)
            waited += 1
            out = nil
            status = SecItemCopyMatching(lookup as CFDictionary, &out)
        }
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw VaultError.keychain(status) }
        guard let data = out as? Data, data.count == 32 else { throw VaultError.corrupt("密钥格式有误。") }
        return SymmetricKey(data: data)
    }

    /// ~3 s of retries at 200 ms. Enough for keychain login, short enough not to stall startup.
    private static let keychainRetryLimit: UInt32 = 15

    private func writingKey() throws -> SymmetricKey {
        if let existing = try existingKey(Self.current) { return existing }
        let fresh = SymmetricKey(size: .bits256)
        var add = query(Self.current)
        add[kSecValueData as String] = fresh.withUnsafeBytes { Data($0) }
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
        let status = SecItemAdd(add as CFDictionary, nil)
        if status == errSecDuplicateItem, let existing = try existingKey(Self.current) { return existing }
        guard status == errSecSuccess else { throw VaultError.keychain(status) }
        return fresh
    }

    private func locked<T>(nonblocking: Bool = false, _ operation: () throws -> T) throws -> T {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let fd = Darwin.open(file.appendingPathExtension("lock").path, O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        defer { Darwin.close(fd) }
        guard flock(fd, LOCK_EX | (nonblocking ? LOCK_NB : 0)) == 0 else {
            throw POSIXError(.init(rawValue: errno) ?? .EIO)
        }
        return try operation()
    }

    private func contents() throws -> Data? {
        do { return try Data(contentsOf: file) } catch let error as CocoaError
            where error.code == .fileReadNoSuchFile
        { return nil }
    }

    private func writePrivate(_ data: Data, to target: URL) throws {
        let temporary = target.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temporary) }
        try data.write(to: temporary, options: .withoutOverwriting)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: temporary.path)
        guard rename(temporary.path, target.path) == 0 else {
            throw POSIXError(.init(rawValue: errno) ?? .EIO)
        }
    }

    private func seal(_ entries: [Credential], key: SymmetricKey) throws -> Data {
        let clear = try JSONEncoder().encode(entries)
        guard let combined = try AES.GCM.seal(clear, using: key).combined else {
            throw VaultError.corrupt("无法生成密文。")
        }
        return Self.magic + combined
    }

    private func decode(_ blob: Data, key: SymmetricKey) throws -> [Credential] {
        guard blob.starts(with: Self.magic) else { throw VaultError.corrupt("密码库文件头不匹配。") }
        let box = try AES.GCM.SealedBox(combined: blob.dropFirst(Self.magic.count))
        return try JSONDecoder().decode([Credential].self, from: AES.GCM.open(box, using: key))
    }

    public func load() throws -> [Credential] {
        try locked {
            lastRead = nil
            guard let data = try contents() else { return [] }
            if let current = try existingKey(Self.current), let rows = try? decode(data, key: current) {
                lastRead = data
                return rows
            }
            guard let legacy = try existingKey("master-key-v1"), let rows = try? decode(data, key: legacy)
            else {
                throw VaultError.corrupt("密码库无法解密。已保留原文件，请检查钥匙串后重试。")
            }
            let current = try writingKey()
            let migrated = try seal(rows, key: current)
            guard try decode(migrated, key: current) == rows else { throw VaultError.corrupt("迁移校验失败。") }
            var backup = file.appendingPathExtension("v1-backup")
            if FileManager.default.fileExists(atPath: backup.path), try Data(contentsOf: backup) != data {
                backup = backup.appendingPathExtension(UUID().uuidString)
            }
            if !FileManager.default.fileExists(atPath: backup.path) { try writePrivate(data, to: backup) }
            try writePrivate(migrated, to: file)
            lastRead = migrated
            return rows
        }
    }

    @discardableResult
    public func save(_ credentials: [Credential]) throws -> [Credential] {
        try locked {
            let disk = try contents()
            var rows = credentials
            let key: SymmetricKey
            if let lastRead, let disk {
                guard let current = try existingKey(Self.current) else {
                    throw VaultError.corrupt("密码库密钥缺失。")
                }
                let latest = try decode(disk, key: current)
                if disk != lastRead {
                    let original = try decode(lastRead, key: current)
                    guard original.count == latest.count,
                        zip(original, latest).allSatisfy({ $0.0.hasSameEdit(as: $0.1) })
                    else { throw VaultError.corrupt("磁盘上的密码库已变化，请重新读取后再保存。") }
                }
                let uses = latest.reduce(into: [UUID: Date]()) { result, row in
                    if let date = row.lastUsedAt { result[row.id] = max(result[row.id] ?? date, date) }
                }
                for index in rows.indices {
                    if let date = uses[rows[index].id] { rows[index].recordUse(at: date) }
                }
                key = current
            } else {
                guard disk == nil, lastRead == nil else {
                    throw VaultError.corrupt("磁盘上的密码库已变化，请重新读取后再保存。")
                }
                key = try writingKey()
            }
            let data = try seal(rows, key: key)
            try writePrivate(data, to: file)
            lastRead = data
            return rows
        }
    }

    public func scheduleUse(_ id: UUID, at date: Date) {
        usageQueue.async {
            self.pendingUses[id] = max(self.pendingUses[id] ?? date, date)
            guard self.usageWrite == nil else { return }
            let work = DispatchWorkItem { [weak self] in self?.writePendingUses() }
            self.usageWrite = work
            self.usageQueue.asyncAfter(deadline: .now() + 1, execute: work)
        }
    }

    public func flushUses(completion: @escaping @Sendable () -> Void) {
        usageQueue.async {
            self.usageWrite?.cancel()
            self.writePendingUses()
            completion()
        }
    }

    private func writePendingUses() {
        usageWrite = nil
        guard !pendingUses.isEmpty else { return }
        do {
            // Fetch the key before taking the file lock so an authentication delay cannot hold it.
            guard let key = try existingKey(Self.current, interactive: false) else { return }
            try locked(nonblocking: true) {
                guard let data = try contents() else { return }
                var rows = try decode(data, key: key)
                var changed = false
                for index in rows.indices {
                    guard let date = pendingUses[rows[index].id],
                        rows[index].lastUsedAt.map({ $0 < date }) ?? true
                    else { continue }
                    rows[index].recordUse(at: date)
                    changed = true
                }
                if changed { try writePrivate(seal(rows, key: key), to: file) }
            }
            pendingUses.removeAll()
        } catch {
            // An optional usage write must not overwrite or disable credential edits. Try again on use or quit.
        }
    }

    public func matches(host: String) throws -> [Credential] {
        try load().filter { $0.matches(pageHost: host) }.sorted { $0.lastActivity > $1.lastActivity }
    }
}

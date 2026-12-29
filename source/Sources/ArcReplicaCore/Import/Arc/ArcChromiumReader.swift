import CommonCrypto
import Foundation
import SQLite3
import Security

/// Read-only access to the original Arc Chromium profile: history, saved logins and cookies.
/// Values are decrypted with the macOS "Arc Safe Storage" keychain item; nothing is exported.
public enum ArcChromiumReader {
    public struct HistoryRow: Sendable {
        public let url: String
        public let title: String
        public let visitedAt: Date
        public let profilePath: String
    }
    public struct LoginRow: Sendable {
        public let origin: String
        public let host: String
        public let username: String
        public let password: String
        public let profilePath: String
        public let createdAt: Date
        public let lastUsedAt: Date?
    }
    public struct CookieRow: Sendable {
        public let host: String
        public let name: String
        public let value: String
        public let path: String
        public let secure: Bool
        public let httpOnly: Bool
        public let expiresAt: Date?
        public let profilePath: String
    }

    public struct CookieRead: Sendable {
        public var rows: [CookieRow] = []
        /// Cookies dropped because their expiry had already passed. They are not an error, but
        /// they explain why a site lost its session, so the caller can report the number.
        public var expired = 0
    }

    public enum ReadError: LocalizedError {
        case locked
        case missingKey
        case sqlite(String)
        case unavailable(String)
        public var errorDescription: String? {
            switch self {
            case .locked: "原 Arc 正在运行，Chromium 数据库被占用；稍后重试即可。"
            case .missingKey: "钥匙串中没有 Arc Safe Storage，无法解密原登录数据。"
            case .sqlite(let text): "读取原 Arc 数据失败：\(text)"
            case .unavailable(let text): text
            }
        }
    }

    /// Chromium stores the epoch as microseconds since 1601-01-01 UTC.
    public static let epoch = Date(timeIntervalSince1970: -11_644_473_600)

    /// Zero means "no timestamp". Expired cookies can decode into 1601, so no 1970 clamp here.
    public static func decodeTime(_ value: Int64) -> Date? {
        guard value > 0 else { return nil }
        return epoch.addingTimeInterval(Double(value) / 1_000_000)
    }

    static func open(_ file: URL) throws -> OpaquePointer {
        var connection: OpaquePointer?
        let uri = "file:\(file.path)?mode=ro&immutable=1"
        // The database can be locked by a live Arc; a quiet retry covers the copy-in-progress case.
        for attempt in 0..<3 {
            if sqlite3_open_v2(uri, &connection, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil) == SQLITE_OK,
                let connection
            {
                return connection
            }
            if let connection { sqlite3_close(connection) }
            if attempt < 2 { usleep(120_000) }
        }
        throw ReadError.locked
    }

    static func text(_ statement: OpaquePointer?, _ index: Int32) -> String {
        guard let pointer = sqlite3_column_text(statement, index) else { return "" }
        return String(cString: pointer)
    }

    /// Profile subdirectory ("Default", "Profile 1") normalized to the Arc profile path.
    public static func profilePath(_ raw: String?) -> String {
        let name = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Default" : name
    }

    public static func history(from database: URL, profilePath: String = "Default") throws -> [HistoryRow] {
        let connection = try open(database)
        defer { sqlite3_close(connection) }
        let sql = """
            SELECT u.url, COALESCE(u.title, ''), u.last_visit_time, u.visit_count
            FROM urls u WHERE u.url LIKE 'http%' AND u.last_visit_time > 0
            ORDER BY u.last_visit_time DESC
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw ReadError.sqlite("History 表结构无效")
        }
        defer { sqlite3_finalize(statement) }
        var rows: [HistoryRow] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let date = decodeTime(sqlite3_column_int64(statement, 2)) else { continue }
            rows.append(
                HistoryRow(
                    url: text(statement, 0), title: text(statement, 1), visitedAt: date,
                    profilePath: profilePath))
        }
        return rows
    }

    public static func logins(from database: URL, key: Data, profilePath: String = "Default") throws
        -> [LoginRow]
    {
        let connection = try open(database)
        defer { sqlite3_close(connection) }
        let sql = """
            SELECT origin_url, username_value, password_value, date_created, date_last_used
            FROM logins WHERE username_value != '' AND length(password_value) > 3
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw ReadError.sqlite("Login Data 表结构无效")
        }
        defer { sqlite3_finalize(statement) }
        var rows: [LoginRow] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let origin = text(statement, 0)
            guard let host = URL(string: origin)?.host, !host.isEmpty else { continue }
            let count = Int(sqlite3_column_bytes(statement, 2))
            guard count > 3,
                let bytes = sqlite3_column_blob(statement, 2), count > 0
            else { continue }
            let encrypted = Data(bytes: bytes, count: count)
            guard let password = decrypt(encrypted, key: key), !password.isEmpty else { continue }
            rows.append(
                LoginRow(
                    origin: origin, host: host, username: text(statement, 1), password: password,
                    profilePath: profilePath,
                    createdAt: decodeTime(sqlite3_column_int64(statement, 3)) ?? Date(),
                    lastUsedAt: decodeTime(sqlite3_column_int64(statement, 4))))
        }
        return rows
    }

    public static func cookies(from database: URL, key: Data, profilePath: String = "Default") throws
        -> [CookieRow]
    {
        try cookieRead(from: database, key: key, profilePath: profilePath).rows
    }

    public static func cookieRead(from database: URL, key: Data, profilePath: String = "Default")
        throws -> CookieRead
    {
        let connection = try open(database)
        defer { sqlite3_close(connection) }
        let sql = """
            SELECT host_key, name, encrypted_value, value, path, is_secure, is_httponly, expires_utc
            FROM cookies WHERE host_key != ''
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(connection, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw ReadError.sqlite("Cookies 表结构无效")
        }
        defer { sqlite3_finalize(statement) }
        var result = CookieRead()
        while sqlite3_step(statement) == SQLITE_ROW {
            var value = text(statement, 3)
            if value.isEmpty {
                let count = Int(sqlite3_column_bytes(statement, 2))
                if count > 3, let bytes = sqlite3_column_blob(statement, 2) {
                    value = decrypt(Data(bytes: bytes, count: count), key: key) ?? ""
                }
            }
            guard !value.isEmpty else { continue }
            let expiry = decodeTime(sqlite3_column_int64(statement, 7))
            // Cookies that already expired only add noise to the fresh WebKit store.
            if let expiry, expiry < Date() {
                result.expired += 1
                continue
            }
            result.rows.append(
                CookieRow(
                    host: text(statement, 0), name: text(statement, 1), value: value,
                    path: text(statement, 4).isEmpty ? "/" : text(statement, 4),
                    secure: sqlite3_column_int(statement, 5) == 1,
                    httpOnly: sqlite3_column_int(statement, 6) == 1, expiresAt: expiry,
                    profilePath: profilePath))
        }
        return result
    }

    /// Reads the "Arc Safe Storage" password from the login keychain. Existence only, no export.
    /// `ARC_REPLICA_SKIP_KEYCHAIN=1` avoids the authorization prompt in unattended checks.
    public static func safeStorageKey(service: String = "Arc Safe Storage") throws -> Data {
        if ProcessInfo.processInfo.environment["ARC_REPLICA_SKIP_KEYCHAIN"] == "1" {
            throw ReadError.unavailable("已跳过钥匙串授权（ARC_REPLICA_SKIP_KEYCHAIN=1）。")
        }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let password = result as? Data, !password.isEmpty else {
            throw ReadError.missingKey
        }
        var key = [UInt8](repeating: 0, count: 16)
        let salt = Data("saltysalt".utf8)
        let derived = password.withUnsafeBytes { passwordBytes in
            salt.withUnsafeBytes { saltBytes in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2), passwordBytes.bindMemory(to: CChar.self).baseAddress,
                    password.count, saltBytes.bindMemory(to: UInt8.self).baseAddress, salt.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA1), 1003, &key, key.count)
            }
        }
        guard derived == kCCSuccess else { throw ReadError.unavailable("派生密钥失败") }
        return Data(key)
    }

    /// Chrome's macOS scheme: AES-128-CBC, PBKDF2-derived key, 16 space bytes as IV.
    public static func decrypt(_ data: Data, key: Data) -> String? {
        guard data.count > 3, data.prefix(3) == Data("v10".utf8) else { return nil }
        let ciphertext = data.dropFirst(3)
        guard !ciphertext.isEmpty, ciphertext.count % kCCBlockSizeAES128 == 0 else { return nil }
        let iv = [UInt8](repeating: 0x20, count: 16)
        var output = [UInt8](repeating: 0, count: ciphertext.count + kCCBlockSizeAES128)
        var moved = 0
        let status = key.withUnsafeBytes { keyBytes in
            ciphertext.withUnsafeBytes { cipherBytes in
                CCCrypt(
                    CCOperation(kCCDecrypt), CCAlgorithm(kCCAlgorithmAES), 0,
                    keyBytes.baseAddress, key.count, iv, cipherBytes.baseAddress, cipherBytes.count,
                    &output, output.count, &moved)
            }
        }
        guard status == kCCSuccess, moved > 0 else { return nil }
        let padding = Int(output[moved - 1])
        guard (1...16).contains(padding), padding <= moved else { return nil }
        let clear = output.prefix(moved - padding)
        return String(decoding: clear, as: UTF8.self)
    }
}

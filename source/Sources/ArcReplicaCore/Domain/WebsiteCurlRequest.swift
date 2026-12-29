import Foundation

public enum WebsiteCurlError: LocalizedError {
    case invalidSyntax, missingURL, differentOrigin, unsupportedOption(String), invalidHeader
    case credentials, unsupportedMethod, fileArgument, tooLarge

    public var errorDescription: String? {
        switch self {
        case .invalidSyntax: "请粘贴一条完整的 cURL 命令，检查引号、续行和参数。"
        case .missingURL: "请提供一个 HTTP(S) 网址或以 / 开头的本站路径。"
        case .differentOrigin: "请求必须与当前页的协议、主机和端口相同。"
        case .unsupportedOption(let flag): "不支持参数 \(flag)。请使用浏览器复制的 cURL (bash)。"
        case .invalidHeader: "请求头格式无效，请使用 -H '名称: 值'。"
        case .credentials: "请移除 Authorization 等身份凭据。请求会自动使用本站 Cookie。"
        case .unsupportedMethod: "请检查请求方法。GET 和 HEAD 不能附带正文，可用 -G 转成查询参数。"
        case .fileArgument: "不支持读取本地文件。请直接粘贴请求内容。"
        case .tooLarge: "命令过长，请将内容缩减到 256 KB 以内。"
        }
    }
}

/// Browser “Copy as cURL (bash)” is an import format, never a program to launch.
/// Keep the editable command in Step.target. WebKit supplies all ambient credentials at run time.
public struct WebsiteCurlRequest: Sendable {
    public let url: URL
    public let method: String
    public let headers: [[String]]
    public let body: String?
    public let followRedirects: Bool
    public let savedCommand: String
    public let removedCookies: Bool

    public init(_ command: String, relativeTo address: String) throws {
        guard command.utf8.count <= 256 * 1024 else { throw WebsiteCurlError.tooLarge }
        let words = try WebsiteCurlLexer.words(command)
        guard let first = words.first, ["curl", "/usr/bin/curl"].contains(first) else {
            throw WebsiteCurlError.invalidSyntax
        }
        var rawURL: String?
        var verb: String?
        var fields = [[String]]()
        var data = [String]()
        var get = false, json = false, follow = false, cookies = false
        var kept = [ArraySlice<String>]()
        var i = 1
        while i < words.count {
            let start = i
            let word = words[i]
            i += 1
            var flag = word
            var attached: String?
            if word.hasPrefix("--"), let equal = word.firstIndex(of: "=") {
                flag = String(word[..<equal])
                attached = String(word[word.index(after: equal)...])
            } else if word.count > 2, ["-X", "-H", "-d", "-b", "-A", "-e"].contains(String(word.prefix(2))) {
                flag = String(word.prefix(2))
                attached = String(word.dropFirst(2))
            }
            func argument() throws -> String {
                if let attached { return attached }
                guard i < words.count else { throw WebsiteCurlError.invalidSyntax }
                defer { i += 1 }
                return words[i]
            }
            switch flag {
            case "-X", "--request": verb = try argument().uppercased()
            case "-H", "--header":
                let line = try argument()
                guard !line.hasPrefix("@") else { throw WebsiteCurlError.fileArgument }
                guard let colon = line.firstIndex(of: ":"), !Self.invalidFieldValue(line) else {
                    throw WebsiteCurlError.invalidHeader
                }
                let name = line[..<colon].trimmingCharacters(in: .whitespaces)
                let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty, name.utf8.allSatisfy(Self.isTokenByte) else { throw WebsiteCurlError.invalidHeader }
                let key = name.lowercased()
                if key == "cookie" || key == "cookie2" { cookies = true; continue }
                if key == "authorization" || key == "proxy-authorization" { throw WebsiteCurlError.credentials }
                // Browser-controlled values from a copied request go stale and cannot be set by fetch.
                if key.hasPrefix("sec-") || key.hasPrefix("proxy-") || Self.browserHeaders.contains(key) { continue }
                fields.append([name, value])
            case "-b", "--cookie":
                _ = try argument()
                cookies = true
                continue
            case "-A", "--user-agent", "-e", "--referer":
                _ = try argument()
                continue
            case "-d", "--data", "--data-ascii", "--data-raw", "--data-binary", "--json", "--data-urlencode":
                let value = try argument()
                if flag != "--data-raw", value.hasPrefix("@") { throw WebsiteCurlError.fileArgument }
                if flag == "--data-urlencode" {
                    data.append(try Self.formValue(value))
                } else {
                    if flag == "--json" { json = true }
                    data.append(value)
                }
            case "--url":
                guard rawURL == nil else { throw WebsiteCurlError.missingURL }
                rawURL = try argument()
            case "--location", "--get", "--head", "--compressed", "--silent", "--show-error", "--fail",
                "--fail-with-body", "--globoff", "--include":
                guard attached == nil else { throw WebsiteCurlError.invalidSyntax }
                if flag == "--location" { follow = true }
                if flag == "--get" { get = true }
                if flag == "--head" { verb = "HEAD" }
            case let options where options.hasPrefix("-"):
                guard options.count > 1, options.dropFirst().allSatisfy({ "LGIsSfgi".contains($0) }) else {
                    throw WebsiteCurlError.unsupportedOption(String(flag.prefix(32)))
                }
                if options.contains("L") { follow = true }
                if options.contains("G") { get = true }
                if options.contains("I") { verb = "HEAD" }
            default:
                guard rawURL == nil else { throw WebsiteCurlError.missingURL }
                rawURL = word
            }
            kept.append(words[start..<i])
        }

        guard var rawURL, !rawURL.isEmpty, !rawURL.contains("\\"), !Self.invalidFieldValue(rawURL),
            rawURL.hasPrefix("/") || rawURL.lowercased().hasPrefix("https://") || rawURL.lowercased().hasPrefix("http://"),
            let base = URL(string: address), let site = CredentialSite(base)
        else { throw WebsiteCurlError.missingURL }
        let payload = data.isEmpty ? nil : data.joined(separator: json ? "" : "&")
        if get, let payload {
            if let fragment = rawURL.firstIndex(of: "#") { rawURL.removeSubrange(fragment...) }
            rawURL += (rawURL.contains("?") ? "&" : "?") + payload
        }
        guard let resolved = URL(string: rawURL, relativeTo: base)?.absoluteURL,
            resolved.user == nil, resolved.password == nil, CredentialSite(resolved)?.origin == site.origin
        else { throw WebsiteCurlError.differentOrigin }
        self.url = resolved
        body = get ? nil : payload
        method = verb ?? (body == nil ? "GET" : "POST")
        guard ["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"].contains(method),
            body == nil || (method != "GET" && method != "HEAD")
        else { throw WebsiteCurlError.unsupportedMethod }

        func addDefault(_ name: String, _ value: String) {
            if !fields.contains(where: { $0[0].caseInsensitiveCompare(name) == .orderedSame }) {
                fields.append([name, value])
            }
        }
        if body != nil { addDefault("Content-Type", json ? "application/json" : "application/x-www-form-urlencoded") }
        if json { addDefault("Accept", "application/json") }
        headers = fields
        followRedirects = follow
        removedCookies = cookies
        // Preserve the user's formatting unless stale headers were dropped. Requote whole
        // arguments so that removing a cookie cannot change the meaning of a later argument.
        if kept.reduce(0, { $0 + $1.count }) == words.count - 1 {
            savedCommand = command
        } else {
            let groups = kept.map { $0.map(Self.quoted).joined(separator: " ") }
            savedCommand = "curl " + groups.joined(separator: " \\\n  ")
            guard savedCommand.utf8.count <= 256 * 1024 else { throw WebsiteCurlError.tooLarge }
        }
    }

    private static func quoted(_ word: String) -> String {
        if word.hasPrefix("-"), word.allSatisfy({ $0.isLetter || $0 == "-" }) { return word }
        return "'" + word.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private static let browserHeaders: Set<String> = [
        "accept-encoding", "connection", "content-length", "host", "origin", "referer", "user-agent",
        "transfer-encoding", "te", "upgrade", "trailer", "expect", "keep-alive", "set-cookie",
    ]

    private static func isTokenByte(_ byte: UInt8) -> Bool {
        (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte)
            || "!#$%&'*+-.^_`|~".utf8.contains(byte)
    }

    private static func invalidFieldValue(_ value: String) -> Bool {
        value.utf8.contains { ($0 < 32 && $0 != 9) || $0 == 127 }
    }

    private static func formValue(_ input: String) throws -> String {
        let pair = input.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
        guard !pair[0].contains("@") else { throw WebsiteCurlError.fileArgument }
        let prefix = pair.count == 2 && !pair[0].isEmpty ? String(pair[0]) + "=" : ""
        guard let raw = pair.last, let value = TextConversions.encodeURLComponent(String(raw)) else {
            throw WebsiteCurlError.invalidSyntax
        }
        return prefix + value
    }
}

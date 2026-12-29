import Foundation

/// Tokenize a single pasted bash command. Only quoting and literal escapes are interpreted.
enum WebsiteCurlLexer {
    static func words(_ input: String) throws -> [String] {
        let chars = Array(input)
        var i = 0
        var words = [String]()
        var word = [UInt8]()
        var inWord = false
        var quote: Character?
        var ansi = false

        func endWord() throws {
            guard inWord else { return }
            guard let text = String(bytes: word, encoding: .utf8), !word.contains(0) else {
                throw WebsiteCurlError.invalidSyntax
            }
            words.append(text)
            word.removeAll(keepingCapacity: true)
            inWord = false
        }

        func appendEscape(_ escaped: Character) throws {
            switch escaped {
            case "\\", "'", "\"", "?": word.append(contentsOf: escaped.utf8)
            case "a": word.append(7)
            case "b": word.append(8)
            case "e", "E": word.append(27)
            case "f": word.append(12)
            case "n": word.append(10)
            case "r": word.append(13)
            case "t": word.append(9)
            case "v": word.append(11)
            case "x", "u", "U", "0"..."7":
                let octal = escaped != "x" && escaped != "u" && escaped != "U"
                if octal { i -= 1 }
                let radix = octal ? 8 : 16
                let limit = octal ? 3 : escaped == "x" ? 2 : escaped == "u" ? 4 : 8
                let start = i
                var value = 0
                while i < chars.count, i - start < limit, chars[i].isASCII,
                    let digit = chars[i].hexDigitValue, digit < radix
                {
                    value = value * radix + digit
                    i += 1
                }
                guard i > start else { throw WebsiteCurlError.invalidSyntax }
                if octal || escaped == "x" {
                    word.append(UInt8(truncatingIfNeeded: value))
                } else if let scalar = UnicodeScalar(value) {
                    word.append(contentsOf: scalar.utf8)
                } else { throw WebsiteCurlError.invalidSyntax }
            default:
                word.append(92)
                word.append(contentsOf: escaped.utf8)
            }
        }

        while i < chars.count {
            let c = chars[i]
            i += 1
            if c == quote {
                quote = nil
                ansi = false
                continue
            }
            if quote == nil {
                if c == " " || c == "\t" { try endWord(); continue }
                if c.isNewline {
                    try endWord()
                    if words.isEmpty { continue }
                    guard chars[i...].allSatisfy(\.isWhitespace) else { throw WebsiteCurlError.invalidSyntax }
                    break
                }
                if c == "$", i < chars.count, chars[i] == "'" {
                    ansi = true
                    quote = "'"
                    inWord = true
                    i += 1
                    continue
                }
                if c == "'" || c == "\"" { quote = c; inWord = true; continue }
                if ";|&<>()".contains(c) { throw WebsiteCurlError.invalidSyntax }
            }
            if c == "\\", quote != "'" || ansi {
                guard i < chars.count else { throw WebsiteCurlError.invalidSyntax }
                let escaped = chars[i]
                i += 1
                if escaped.isNewline { continue } // Swift treats CRLF as one Character.
                inWord = true
                if ansi {
                    try appendEscape(escaped)
                } else {
                    if quote == "\"", !"\\\"$`".contains(escaped) { word.append(92) }
                    word.append(contentsOf: escaped.utf8)
                }
                continue
            }
            if quote != "'", c == "`" || c == "$" { throw WebsiteCurlError.invalidSyntax }
            inWord = true
            word.append(contentsOf: c.utf8)
        }
        guard quote == nil else { throw WebsiteCurlError.invalidSyntax }
        try endWord()
        return words
    }
}

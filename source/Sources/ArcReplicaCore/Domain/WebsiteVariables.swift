import Foundation

/// Fills `{{...}}` placeholders in website automation text.
/// Values are inserted once and never scanned again. Nothing is executed and the clipboard is not read.
public enum WebsiteVariables {
    private static let maxTemplateLength = 65_536
    private static let maxResultLength = 262_144
    private static let maxPlaceholders = 256
    private static let maxTokenLength = 1_024
    private static let maxPathDepth = 32
    private static let maxJSONLength = 262_144

    public static func expand(
        _ template: String,
        url: URL,
        input: String?,
        clipboard: String?,
        responses: [Int: String],
        now: Date = Date()
    ) -> String? {
        guard template.utf8.count <= maxTemplateLength else { return nil }
        guard let pieces = placeholders(in: template), pieces.count <= maxPlaceholders else { return nil }

        var result = ""
        result.reserveCapacity(min(template.count, maxResultLength))
        for piece in pieces {
            let text: String
            switch piece {
            case .literal(let literal):
                text = literal
            case .token(let token):
                guard let value = value(for: token, url: url, input: input, clipboard: clipboard, responses: responses, now: now) else {
                    return nil
                }
                text = value
            }
            guard result.utf8.count + text.utf8.count <= maxResultLength else { return nil }
            result.append(text)
        }
        return result
    }

    public static func requiresInput(_ template: String) -> Bool {
        template.contains("{{input}}")
    }

    public static func requiresClipboard(_ template: String) -> Bool {
        template.contains("{{clipboard}}")
    }

    private enum Piece {
        case literal(String)
        case token(String)
    }

    private static func placeholders(in template: String) -> [Piece]? {
        var pieces: [Piece] = []
        var literal = ""
        var index = template.startIndex

        while index < template.endIndex {
            let character = template[index]
            if character != "{" {
                literal.append(character)
                index = template.index(after: index)
                continue
            }
            let next = template.index(after: index)
            guard next < template.endIndex, template[next] == "{" else {
                literal.append(character)
                index = next
                continue
            }
            if !literal.isEmpty {
                pieces.append(.literal(literal))
                literal = ""
            }
            let bodyStart = template.index(after: next)
            guard let close = template.range(of: "}}", range: bodyStart..<template.endIndex) else {
                return nil
            }
            let token = String(template[bodyStart..<close.lowerBound])
            guard token.count <= maxTokenLength, !token.isEmpty, !token.contains("{"), !token.contains("}") else {
                return nil
            }
            pieces.append(.token(token))
            index = close.upperBound
        }
        if !literal.isEmpty {
            pieces.append(.literal(literal))
        }
        return pieces
    }

    private static func value(
        for token: String,
        url: URL,
        input: String?,
        clipboard: String?,
        responses: [Int: String],
        now: Date
    ) -> String? {
        switch token {
        case "date":
            return format(day: now)
        case "yesterday":
            guard let day = Calendar.current.date(byAdding: .day, value: -1, to: now) else { return nil }
            return format(day: day)
        case "timestamp":
            return String(Int(now.timeIntervalSince1970))
        case "input":
            return bounded(input)
        case "clipboard":
            return bounded(clipboard)
        default:
            if token.hasPrefix("url.param.") {
                let name = String(token.dropFirst("url.param.".count))
                guard !name.isEmpty, !name.contains(where: \.isNewline) else { return nil }
                return queryValue(named: name, url: url)
            }
            if token.hasPrefix("step") {
                return stepValue(token, responses: responses)
            }
            return nil
        }
    }

    private static func bounded(_ value: String?) -> String? {
        guard let value, value.count <= maxResultLength else { return nil }
        return value
    }

    private static func format(day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: day)
    }

    private static func queryValue(named name: String, url: URL) -> String? {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else {
            return nil
        }
        let matches = items.filter { $0.name == name }
        guard matches.count == 1, let value = matches[0].value, value.count <= maxResultLength else {
            return nil
        }
        return value
    }

    private static func reference(_ token: String) -> (number: Int, path: String)? {
        let parts = token.split(separator: ".", maxSplits: 2, omittingEmptySubsequences: false)
        guard parts.count >= 2, parts[0].hasPrefix("step"), parts[1] == "response" else { return nil }
        let digits = parts[0].dropFirst(4)
        guard digits.first != "0", digits.allSatisfy(\.isNumber), let number = Int(digits), number > 0 else { return nil }
        let path = parts.count == 3 ? String(parts[2]) : ""
        guard parts.count != 3 || (!path.isEmpty && !path.hasPrefix(".") && !path.hasSuffix(".") && !path.contains(".."))
        else { return nil }
        return (number, path)
    }

    private static func stepValue(_ token: String, responses: [Int: String]) -> String? {
        guard let reference = reference(token), let json = responses[reference.number], json.utf8.count <= maxJSONLength
        else { return nil }
        return jsonValue(json, path: reference.path)
    }

    /// Validate before the first click or request. JSON fields themselves exist only after the response.
    public static func invalidStep(in rule: WebsiteFillRule, url: URL, input: String?, clipboard: String?) -> Int? {
        var requests = Set<Int>()
        for (index, step) in rule.steps.enumerated() where step.isEnabled {
            if step.action == .curl { requests.insert(index + 1) }
            guard step.action == .fill, step.useVariables == true else { continue }
            guard step.text.utf8.count <= maxTemplateLength, let pieces = placeholders(in: step.text),
                  pieces.count <= maxPlaceholders else { return index }
            for case .token(let token) in pieces {
                if let reference = reference(token) {
                    guard requests.contains(reference.number) else { return index }
                } else if value(for: token, url: url, input: input, clipboard: clipboard, responses: [:], now: Date()) == nil {
                    return index
                }
            }
        }
        return nil
    }

    private static func jsonValue(_ json: String, path: String) -> String? {
        let components = path.isEmpty ? [] : path.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard components.count <= maxPathDepth, components.allSatisfy({ !$0.isEmpty && $0.count <= maxTokenLength }) else {
            return nil
        }
        guard let data = json.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
            return nil
        }
        var current: Any = root
        for component in components {
            if let object = current as? [String: Any] {
                guard let next = object[component] else { return nil }
                current = next
            } else if let array = current as? [Any] {
                guard let offset = arrayIndex(component), array.indices.contains(offset) else { return nil }
                current = array[offset]
            } else {
                return nil
            }
        }
        return jsonScalar(current)
    }

    private static func arrayIndex(_ component: String) -> Int? {
        guard !component.isEmpty, component.count <= 9, component.allSatisfy(\.isNumber) else { return nil }
        if component.count > 1, component.first == "0" { return nil }
        return Int(component)
    }

    private static func jsonScalar(_ value: Any) -> String? {
        if value is NSNull { return nil }
        if let text = value as? String {
            return text.count <= maxResultLength ? text : nil
        }
        guard let number = value as? NSNumber else { return nil }
        let rendered: String
        if CFGetTypeID(number) == CFBooleanGetTypeID() {
            rendered = number.boolValue ? "true" : "false"
        } else {
            // Keep integer IDs exact. Converting a rounded Double back to Int64 may trap.
            guard number.doubleValue.isFinite else { return nil }
            rendered = number.stringValue
        }
        return rendered.count <= maxResultLength ? rendered : nil
    }
}

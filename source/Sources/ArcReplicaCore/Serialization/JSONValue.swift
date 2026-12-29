import Foundation

public enum JSONValue: Codable, Equatable, Sendable {
    case object([String: JSONValue])
    case array([JSONValue])
    case string(String)
    case integer(Int64)
    case number(Double)
    case bool(Bool)
    case null
    private enum ObjectKey: CodingKey {}

    // Sidebar object fields commonly contain another object. Keep arrays on the
    // scalar-first path so primitive lists do not probe a keyed container per value.
    private struct ObjectField: Decodable {
        let value: JSONValue
        init(from decoder: Decoder) throws {
            if (try? decoder.container(keyedBy: ObjectKey.self)) != nil {
                value = try JSONValue.object(in: decoder.singleValueContainer())
            } else {
                value = try JSONValue(from: decoder)
            }
        }
    }
    private static func object(in container: SingleValueDecodingContainer) throws -> Self {
        .object(try container.decode([String: ObjectField].self).mapValues(\.value))
    }
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            self = .null
        } else if let v = try? c.decode(Bool.self) {
            self = .bool(v)
        } else if let v = try? c.decode(Int64.self) {
            self = .integer(v)
        } else if let v = try? c.decode(Double.self) {
            self = .number(v)
        } else if let v = try? c.decode(String.self) {
            self = .string(v)
        } else if let v = try? c.decode([JSONValue].self) {
            self = .array(v)
        } else {
            self = try Self.object(in: c)
        }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .object(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .integer(let v): try c.encode(v)
        case .number(let v): try c.encode(v)
        case .bool(let v): try c.encode(v)
        case .null: try c.encodeNil()
        }
    }
    public subscript(_ key: String) -> JSONValue {
        if case .object(let v) = self { return v[key] ?? .null }
        return .null
    }
    public var object: [String: JSONValue] {
        if case .object(let v) = self { return v }
        return [:]
    }
    public var array: [JSONValue] {
        if case .array(let v) = self { return v }
        return []
    }
    public var string: String? {
        if case .string(let v) = self { return v }
        return nil
    }
    public var double: Double? {
        if case .number(let v) = self { return v }
        if case .integer(let v) = self { return Double(v) }
        return nil
    }
    public var bool: Bool? {
        if case .bool(let v) = self { return v }
        return nil
    }
    public static func read(_ file: URL) throws -> JSONValue {
        try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
    }
    public var pairs: [(JSONValue, JSONValue)] {
        if case .object(let value) = self { return value.keys.sorted().map { (.string($0), value[$0]!) } }
        let values = array
        guard values.count.isMultiple(of: 2) else { return [] }
        return stride(from: 0, to: values.count, by: 2).map { (values[$0], values[$0 + 1]) }
    }
    public static func == (lhs: JSONValue, rhs: JSONValue) -> Bool {
        switch (lhs, rhs) {
        case (.object(let a), .object(let b)): return a == b
        case (.array(let a), .array(let b)): return a == b
        case (.string(let a), .string(let b)): return a == b
        case (.integer(let a), .integer(let b)): return a == b
        case (.number(let a), .number(let b)): return a == b
        case (.integer(let a), .number(let b)), (.number(let b), .integer(let a)):
            return Int64(exactly: b) == a
        case (.bool(let a), .bool(let b)): return a == b
        case (.null, .null): return true
        default: return false
        }
    }
}

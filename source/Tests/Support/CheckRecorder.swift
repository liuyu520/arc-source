import Foundation

/// Shared by command-line checks; requires neither XCTest nor a third-party runner.
public final class CheckRecorder {
    private struct Check: Encodable {
        let name: String
        let passed: Bool
        var expected: String?
        var observed: String?
        var error: String?

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(name, forKey: .name)
            try container.encode(passed, forKey: .passed)
            try container.encodeIfPresent(expected, forKey: .expected)
            try container.encodeIfPresent(observed, forKey: .observed)
            try container.encodeIfPresent(error, forKey: .error)
        }

        private enum CodingKeys: String, CodingKey {
            case name, passed, expected, observed, error
        }
    }
    private struct Report: Encodable {
        let checks: [Check]
        let passed: Int
        let failed: Int
    }
    private var checks: [Check] = []
    public var failed: Int { checks.filter { !$0.passed }.count }

    public init() {}

    public func record(
        _ name: String, passed: Bool, expected: String? = nil, observed: String? = nil, error: String? = nil
    ) {
        checks.append(Check(name: name, passed: passed, expected: expected, observed: observed, error: error))
    }

    public func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(Report(checks: checks, passed: checks.count - failed, failed: failed))
    }
}

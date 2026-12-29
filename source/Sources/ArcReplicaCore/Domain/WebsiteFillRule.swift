import Foundation

public struct WebsiteFillRule: Codable, Equatable, Sendable {
    public struct Step: Codable, Equatable, Sendable {
        public enum Action: String, Codable, Sendable { case fill, click, waitForElement, curl }
        public let action: Action
        public var target: String
        public var text: String
        public var isEnabled: Bool
        /// Opt in per field. Existing templates and recorded input stay literal.
        public var useVariables: Bool?

        public init(_ action: Action, target: String = "", text: String = "", isEnabled: Bool = true) {
            self.action = action
            self.target = target
            self.text = text
            self.isEnabled = isEnabled
        }

        public init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            useVariables = try values.decodeIfPresent(Bool.self, forKey: .useVariables)
            action = try values.decode(Action.self, forKey: .action)
            target = try values.decode(String.self, forKey: .target)
            text = try values.decode(String.self, forKey: .text)
            isEnabled = try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        }

        /// Paused drafts can be incomplete, but pasted cURL credentials must never bypass sanitization.
        public func prepared(for address: String) -> Self? {
            guard !isEnabled || isConfigured else { return nil }
            var step = self
            step.target = target.trimmingCharacters(in: .whitespacesAndNewlines)
            if action == .curl {
                step.text = ""
                if step.target.isEmpty { return step }
                guard let request = try? WebsiteCurlRequest(target, relativeTo: address) else { return nil }
                step.target = request.savedCommand
            }
            return step
        }

        public var isConfigured: Bool {
            !target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (action != .fill || !text.isEmpty)
        }
    }

    public var steps: [Step]
    public var onVisit: Bool
    public var name: String?
    public var scope: Scope?
    public var ignoredParameters: [String]?
    public var shortcut: Int?
    public var paused: Bool?
    public var hasEnabledSteps: Bool { steps.contains(where: \.isEnabled) }

    public init(steps: [Step], onVisit: Bool = true) {
        self.steps = steps
        self.onVisit = onVisit
    }

    public init(field: String, text: String, onVisit: Bool = true) {
        self.init(steps: [Step(.fill, target: field, text: text)], onVisit: onVisit)
    }

    private enum CodingKeys: String, CodingKey { case steps, onVisit, name, scope, ignoredParameters, shortcut, paused }
    private enum LegacyKeys: String, CodingKey { case field, text }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decodeIfPresent(String.self, forKey: .name)
        scope = try values.decodeIfPresent(Scope.self, forKey: .scope)
        ignoredParameters = try values.decodeIfPresent([String].self, forKey: .ignoredParameters)
        shortcut = try values.decodeIfPresent(Int.self, forKey: .shortcut)
        paused = try values.decodeIfPresent(Bool.self, forKey: .paused)
        onVisit = try values.decodeIfPresent(Bool.self, forKey: .onVisit) ?? true
        if values.contains(.steps) {
            steps = try values.decode([Step].self, forKey: .steps)
        } else {
            let legacy = try decoder.container(keyedBy: LegacyKeys.self)
            steps = [try Step(.fill, target: legacy.decode(String.self, forKey: .field),
                              text: legacy.decode(String.self, forKey: .text))]
        }
    }

    /// The query may identify a tenant and the fragment may identify a different SPA form.
    public static func address(for url: URL?) -> String? {
        guard let url, let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
            ["http", "https"].contains(parts.scheme?.lowercased() ?? ""), parts.host?.isEmpty == false,
            parts.user == nil, parts.password == nil
        else { return nil }
        return parts.normalizedTabAddress
    }

    public static func suggestion(for url: URL) -> Self? {
        guard url.scheme == "https", url.host?.lowercased() == "imanufacture.dingtalk.com",
            url.port == nil || url.port == 443, url.path == "/index3", url.fragment == "/dictionary"
        else { return nil }
        return Self(field: "key", text: "aflow_domain_config_path")
    }
}

import Foundation
import Translation

enum SystemTranslation {
    static func translate(_ text: String) async throws -> String {
        if #available(macOS 26.0, *) {
            return try await TranslationBridge.translate(text)
        }
        throw TranslationUnavailable()
    }
}

struct TranslationUnavailable: Error, LocalizedError {
    var errorDescription: String? { "系统翻译不可用。" }
}

@available(macOS 26.0, *)
private enum TranslationBridge {
    static func translate(_ text: String) async throws -> String {
        let sample = String(text.prefix(2000))
        let chinese = sample.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
        let session = TranslationSession(
            installedSource: Locale.Language(identifier: chinese ? "zh-Hans" : "en"),
            target: Locale.Language(identifier: chinese ? "en" : "zh-Hans"))
        return try await session.translate(sample).targetText
    }
}

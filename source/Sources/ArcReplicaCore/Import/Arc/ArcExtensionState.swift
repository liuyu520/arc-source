import Foundation

/// Whether an extension was switched off in the original Arc.
///
/// Chromium records the switch in `Secure Preferences` as a non-empty `disable_reasons` array
/// (or `state == 0`), not in the unpacked package. Importing the `Extensions/` folder alone
/// would therefore resurrect every extension as enabled.
public enum ArcExtensionState {
    public static let fileName = "Secure Preferences"

    /// Extension IDs the original profile had disabled. Unreadable input yields an empty set,
    /// which keeps the import permissive instead of failing it.
    public static func disabledIDs(in profileDirectory: URL) -> Set<String> {
        let file = profileDirectory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: file),
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let settings =
                (root["extensions"] as? [String: Any])?["settings"] as? [String: Any]
        else { return [] }
        return Set(
            settings.compactMap { id, value in
                guard let record = value as? [String: Any] else { return nil }
                let reasons = record["disable_reasons"] as? [Int] ?? []
                // Chromium writes `state: 0` for a manual disable; the key is absent when the
                // extension was never touched, so only an explicit 0 counts.
                let state = record["state"] as? Int
                guard !reasons.isEmpty || state == 0 else { return nil }
                return id
            })
    }
}

import Foundation

/// Prefix marker for offline-import notes that still need a later run. The store records these
/// in `arcImport.offlineSkipped`; the settings page splits them from plain informative notes so
/// a guard refusal becomes a visible "retry later" instead of a log line nobody reads.
public enum ArcOfflineGap {
    public static let prefix = "待重试："

    public static func note(_ text: String) -> String { prefix + text }
}

import AppKit
import ArcReplicaCore
import Foundation

/// One settings change that can still be taken back, with the words that say what was done.
struct SettingsUndo {
    let message: String
    /// Puts the session back as it was before the change.
    let restore: (inout BrowserState) -> Void
    /// Undo replaces whatever was offered before it, so two offers with the same words are still
    /// two different steps.
    private let token = UUID()
}

extension BrowserStore {
    /// Shows「<message> · 撤销」in Settings. It goes away on its own after a while, and a later
    /// change replaces it: there is one step to take back, not a history.
    func offerSettingsUndo(_ message: String, restore: @escaping (inout BrowserState) -> Void) {
        settingsUndo = SettingsUndo(message: message, restore: restore)
        settingsUndoTask?.cancel()
        settingsUndoTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            self?.settingsUndo = nil
        }
    }

    func undoSettingsChange() {
        guard let undo = settingsUndo else { return }
        settingsUndo = nil
        settingsUndoTask?.cancel()
        change { undo.restore(&$0) }
        // A shortcut may have been the change, so the menu has to hear about it.
        onCommandsChanged?()
    }

    func dismissSettingsUndo() {
        settingsUndo = nil
        settingsUndoTask?.cancel()
    }
}

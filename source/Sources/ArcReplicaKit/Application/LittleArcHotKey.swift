import AppKit
import Carbon.HIToolbox

/// Register only the configured combination. No global keyboard monitor or Accessibility permission.
@MainActor final class LittleArcHotKey {
    private var registration: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private static let signature: OSType = 0x4C417263 // LArc
    var pressed: (() -> Void)?

    func unregister() {
        if let registration { UnregisterEventHotKey(registration) }
        if let handler { RemoveEventHandler(handler) }
        registration = nil
        handler = nil
    }

    static func keyCode(for shortcut: BrowserShortcut) -> UInt32? {
        guard shortcut.key.count == 1, !shortcut.modifiers.intersection([.command, .control, .option]).isEmpty
        else { return nil }
        // Resolve rebindings against the active layout without posting keyboard events.
        guard let layout = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
            let raw = TISGetInputSourceProperty(layout, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else { return nil }
        let keyboard = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
        for code in 0..<128 {
            var dead: UInt32 = 0
            var length = 0
            var characters = [UniChar](repeating: 0, count: 4)
            let result = UCKeyTranslate(
                keyboard, UInt16(code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, 4, &length, &characters)
            if result == noErr, length == 1,
                String(utf16CodeUnits: characters, count: length).lowercased() == shortcut.key.lowercased()
            { return UInt32(code) }
        }
        return nil
    }

    func configure(_ shortcut: BrowserShortcut?) -> String? {
        unregister()
        guard let shortcut, !shortcut.key.isEmpty else { return nil }
        guard let code = Self.keyCode(for: shortcut) else {
            return "无法将 \(shortcut.display) 注册为全局快捷键，请在「快捷键」中更改。"
        }
        var flags: UInt32 = 0
        if shortcut.modifiers.contains(.command) { flags |= UInt32(cmdKey) }
        if shortcut.modifiers.contains(.option) { flags |= UInt32(optionKey) }
        if shortcut.modifiers.contains(.control) { flags |= UInt32(controlKey) }
        if shortcut.modifiers.contains(.shift) { flags |= UInt32(shiftKey) }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        let installed = InstallEventHandler(target, { _, event, context in
            var key = EventHotKeyID()
            guard let event, let context,
                GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr,
                key.signature == LittleArcHotKey.signature, key.id == 1
            else { return OSStatus(eventNotHandledErr) }
            let owner = Unmanaged<LittleArcHotKey>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { owner.pressed?() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        guard installed == noErr, RegisterEventHotKey(code, flags, id, target, 0, &registration) == noErr else {
            unregister()
            return "无法全局注册 \(shortcut.display)，可能已被其他应用占用。请在「快捷键」中更改。"
        }
        return nil
    }
}

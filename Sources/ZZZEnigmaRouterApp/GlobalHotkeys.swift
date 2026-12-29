import Carbon
import Foundation

enum HotkeyAction: UInt32 {
    case toggleAlignedOverlay = 1   // ⌥⌘M
    case toggleDockedHUD = 2        // ⌥⌘H
    case toggleAutoDetect = 3       // ⌥⌘A
    case forceRealign = 4           // ⌥⌘R
    case resetCleared = 5           // ⌥⌘X
    case toggleHUDLock = 6          // ⌥⌘L
}

/// Registers system-wide global hotkeys via Carbon without requiring Accessibility permissions.
final class GlobalHotkeyManager {
    private var eventHandler: EventHandlerRef?
    private var registeredRefs: [EventHotKeyRef] = []
    private let onTrigger: @Sendable (HotkeyAction) -> Void

    private static let signature: OSType = 0x5A5A4552 // 'ZZER'

    init(onTrigger: @escaping @Sendable (HotkeyAction) -> Void) {
        self.onTrigger = onTrigger
        installHandler()
        registerDefaults()
    }

    deinit {
        for ref in registeredRefs {
            UnregisterEventHotKey(ref)
        }
        if let handler = eventHandler {
            RemoveEventHandler(handler)
        }
    }

    private func installHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr,
                      hotKeyID.signature == GlobalHotkeyManager.signature,
                      let action = HotkeyAction(rawValue: hotKeyID.id)
                else {
                    return OSStatus(eventNotHandledErr)
                }
                let manager = Unmanaged<GlobalHotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                manager.onTrigger(action)
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            &eventHandler
        )
    }

    private func registerDefaults() {
        let mods = UInt32(cmdKey | optionKey)
        register(keyCode: UInt32(kVK_ANSI_M), modifiers: mods, action: .toggleAlignedOverlay)
        register(keyCode: UInt32(kVK_ANSI_H), modifiers: mods, action: .toggleDockedHUD)
        register(keyCode: UInt32(kVK_ANSI_A), modifiers: mods, action: .toggleAutoDetect)
        register(keyCode: UInt32(kVK_ANSI_R), modifiers: mods, action: .forceRealign)
        register(keyCode: UInt32(kVK_ANSI_X), modifiers: mods, action: .resetCleared)
        register(keyCode: UInt32(kVK_ANSI_L), modifiers: mods, action: .toggleHUDLock)
    }

    private func register(keyCode: UInt32, modifiers: UInt32, action: HotkeyAction) {
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: Self.signature, id: action.rawValue)
        let status = RegisterEventHotKey(keyCode, modifiers, id, GetApplicationEventTarget(), 0, &ref)
        if status == noErr, let ref {
            registeredRefs.append(ref)
        }
    }
}

import Carbon

/// Registers only the Monitor chord with the system. No keyboard event monitor or permission is needed.
@MainActor
public final class CarbonMonitorShortcut {
    public static let displayHint = "⌃⌥⌘M"
    private nonisolated static let signature: OSType = 0x494B4D4F // 'IKMO'
    private nonisolated static let identifier: UInt32 = 1
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var onPress: (@MainActor () -> Void)?

    public init() {}

    public func start(onPress: @escaping @MainActor () -> Void) -> Bool {
        stop()
        let target = GetApplicationEventTarget()
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let handlerStatus = InstallEventHandler(target, { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var identity = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                           nil, MemoryLayout<EventHotKeyID>.size, nil, &identity)
            guard status == noErr, identity.signature == CarbonMonitorShortcut.signature,
                  identity.id == CarbonMonitorShortcut.identifier else { return OSStatus(eventNotHandledErr) }
            // The application event target delivers to the application's main event loop.
            return MainActor.assumeIsolated {
                let shortcut = Unmanaged<CarbonMonitorShortcut>.fromOpaque(context).takeUnretainedValue()
                shortcut.onPress?()
                return noErr
            }
        }, 1, &pressed, context, &handler)
        guard handlerStatus == noErr else { stop(); return false }
        let identity = EventHotKeyID(signature: Self.signature, id: Self.identifier)
        let modifiers = UInt32(controlKey | optionKey | cmdKey)
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_M), modifiers, identity, target,
                                        OptionBits(kEventHotKeyExclusive), &hotKey)
        guard status == noErr else { stop(); return false }
        self.onPress = onPress
        return true
    }

    public func stop() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
        onPress = nil
    }
}

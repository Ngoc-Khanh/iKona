import Carbon
import os

/// Registers only the Claude Usage chord; does not monitor general keyboard input.
@MainActor
public final class CarbonClaudeUsageShortcut {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "ClaudeUsage")
    private static let shortcutID = EventHotKeyID(signature: 0x694B6F6E, id: 1) // 'iKon'
    private var eventHandler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?
    private var onRelease: (() -> Void)?

    public init() {}

    isolated deinit {
        stop()
    }

    /// Start while the widget is enabled. Key-up avoids repeated requests when the chord is held.
    public func start(onRelease: @escaping () -> Void) {
        guard hotKey == nil else { return }
        let target = GetApplicationEventTarget()
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let installStatus = InstallEventHandler(target, Self.handleRelease, 1, &eventType, context, &eventHandler)
        guard installStatus == noErr else {
            Self.logger.error("Could not install Claude Usage shortcut handler: \(installStatus)")
            return
        }

        let modifiers = UInt32(controlKey | optionKey | cmdKey)
        let registerStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_U), modifiers, Self.shortcutID, target, UInt32(kEventHotKeyExclusive), &hotKey
        )
        guard registerStatus == noErr else {
            stop()
            Self.logger.error("Could not register Claude Usage shortcut: \(registerStatus)")
            return
        }
        self.onRelease = onRelease
    }

    public func stop() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let eventHandler { RemoveEventHandler(eventHandler) }
        hotKey = nil
        eventHandler = nil
        onRelease = nil
    }

    private static let handleRelease: EventHandlerUPP = { _, event, context in
        guard let event, let context else { return OSStatus(eventNotHandledErr) }
        var id = EventHotKeyID()
        let status = GetEventParameter(
            event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
            nil, MemoryLayout<EventHotKeyID>.size, nil, &id
        )
        guard status == noErr else { return OSStatus(eventNotHandledErr) }

        let shortcut = Unmanaged<CarbonClaudeUsageShortcut>.fromOpaque(context).takeUnretainedValue()
        // Carbon dispatches application-target events on the app's main event loop.
        return MainActor.assumeIsolated { [signature = id.signature, identifier = id.id] in
            guard signature == shortcutID.signature, identifier == shortcutID.id,
                  let onRelease = shortcut.onRelease else { return OSStatus(eventNotHandledErr) }
            onRelease()
            return noErr
        }
    }
}

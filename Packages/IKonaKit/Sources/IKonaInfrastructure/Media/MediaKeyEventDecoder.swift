import IKonaDomain

/// Reads a media key from a system-defined event (`NSEvent.subtype` and `data1`), as `ev_keymap.h`
/// lays it out. Only the first press counts; key-up and auto-repeat are ignored.
nonisolated enum MediaKeyEventDecoder {
    /// System-defined events of this subtype carry the keyboard's auxiliary buttons.
    private static let auxiliaryButtonsSubtype: Int16 = 8
    private static let keyDownState = 0x0A

    private enum KeyType {
        static let next = 17
        static let previous = 18
        /// Sent instead of next/previous by some keyboards.
        static let fast = 19
        static let rewind = 20
    }

    static func mediaKey(subtype: Int16, data1: Int) -> MediaKey? {
        guard subtype == auxiliaryButtonsSubtype else { return nil }
        let keyType = (data1 & 0xFFFF_0000) >> 16
        let flags = data1 & 0xFFFF
        let isKeyDown = (flags & 0xFF00) >> 8 == keyDownState
        let isRepeat = flags & 0x1 != 0
        guard isKeyDown, !isRepeat else { return nil }
        switch keyType {
        case KeyType.next, KeyType.fast: return .nextTrack
        case KeyType.previous, KeyType.rewind: return .previousTrack
        default: return nil
        }
    }
}

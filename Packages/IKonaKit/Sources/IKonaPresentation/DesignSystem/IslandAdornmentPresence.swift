import SwiftUI

/// Whether any compact adornment is out of the island's edge, or still on its way back in.
struct IslandAdornmentPresenceKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension View {
    /// Tells the island that this adornment is out, so a leaving compact island waits for it to go back in.
    func islandAdornmentPresence(_ isOut: Bool) -> some View {
        preference(key: IslandAdornmentPresenceKey.self, value: isOut)
    }
}

/// Which screen shows the island.
public enum IslandDisplay: Sendable, Hashable, CaseIterable {
    /// The screen with a notch, else the main screen.
    case automatic
    /// The screen with the menu bar, with or without a notch.
    case mainDisplay
}

/// Which screens show the island.
public enum IslandDisplay: Sendable, Hashable {
    /// The screen with a notch, else the main screen.
    case automatic
    /// The screen with the menu bar, with or without a notch.
    case mainDisplay
    /// Every connected display, each with an island of its own; the first one is on the `automatic` screen.
    case all
    /// One display. While it is not connected this behaves as `automatic`.
    case specific(ConnectedDisplay)
}

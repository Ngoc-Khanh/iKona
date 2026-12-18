/// How the island is currently shown.
public enum IslandMode: Sendable, Equatable {
    /// No activity is shown. On a screen with a notch the island rests behind it, at its size, and
    /// hovering it expands the island; elsewhere it is not on screen.
    case hidden
    /// A small summary of the displayed activity. Hovering it lets its content react to the pointer; a
    /// click expands it.
    case compact
    /// The full, interactive view of the displayed activity, or the home content when there is none.
    case expanded
}

/// The saved appearance of the expanded island.
public enum IslandAppearance: Sendable, Hashable {
    case `default`
    case clear
    case glass
}

public extension IslandAppearance {
    /// The appearance to draw when only `available` can be drawn: an unavailable choice falls back to Default.
    func resolved(in available: Set<IslandAppearance>) -> IslandAppearance {
        available.contains(self) ? self : .default
    }
}

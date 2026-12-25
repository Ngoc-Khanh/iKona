/// Which way the content is pulled.
public enum IslandPullDirection: Sendable, Equatable {
    case up
    case down
}

/// One pull on the open island, from its first movement to its release.
public struct IslandPull: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        case pulling
        case released
        case cancelled
        /// A click of the wheel: switches at once, with no travel and no direction of its own.
        case clicked
    }

    public let direction: IslandPullDirection
    /// How far the pull has gone from where it started, at least zero.
    public let travel: Double
    /// Releasing now switches the content.
    public let isArmed: Bool
    public let phase: Phase

    public init(
        direction: IslandPullDirection, travel: Double, isArmed: Bool = false, phase: Phase = .pulling
    ) {
        self.direction = direction
        self.travel = travel
        self.isArmed = isArmed
        self.phase = phase
    }
}

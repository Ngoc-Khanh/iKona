/// What asks the island to expand.
public enum IslandExpansionTrigger: Sendable, Equatable {
    /// The pointer rested on the island.
    case hover
    /// The user clicked the island.
    case click
}

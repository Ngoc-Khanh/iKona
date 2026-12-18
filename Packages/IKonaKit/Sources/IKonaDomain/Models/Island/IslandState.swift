/// The island at one point in time. Transitions are computed by `IslandArbiter`.
public struct IslandState: Sendable, Equatable {
    public let mode: IslandMode
    /// Every activity currently published, in presentation order.
    public let activities: [IslandActivity]

    public init(mode: IslandMode, activities: [IslandActivity]) {
        self.mode = mode
        self.activities = activities
    }

    /// Hidden, with no activities.
    public static let initial = IslandState(mode: .hidden, activities: [])
}

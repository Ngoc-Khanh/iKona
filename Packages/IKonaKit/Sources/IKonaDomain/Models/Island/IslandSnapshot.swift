/// What observers of the island receive: its mode and the activity it shows.
public struct IslandSnapshot: Sendable, Equatable {
    public let mode: IslandMode
    public let displayedActivity: IslandActivity?

    public let isPointerInside: Bool

    public init(mode: IslandMode, displayedActivity: IslandActivity?, isPointerInside: Bool = false) {
        self.isPointerInside = isPointerInside
        self.mode = mode
        self.displayedActivity = displayedActivity
    }
}

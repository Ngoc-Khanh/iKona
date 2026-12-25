/// What the island showed when an alert took it over, restored when the last alert leaves.
public struct IslandInterruption: Sendable, Equatable {
    public let mode: IslandMode
    public let activityID: IslandActivity.ID?
    public let pinnedActivityID: IslandActivity.ID?

    public init(mode: IslandMode, activityID: IslandActivity.ID?, pinnedActivityID: IslandActivity.ID?) {
        self.mode = mode
        self.activityID = activityID
        self.pinnedActivityID = pinnedActivityID
    }
}

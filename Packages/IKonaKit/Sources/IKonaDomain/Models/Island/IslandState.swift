/// The island at one point in time. Transitions are computed by `IslandArbiter`.
public struct IslandState: Sendable, Equatable {
    public let mode: IslandMode
    /// Every activity currently published, in presentation order.
    public let activities: [IslandActivity]
    /// Whether the island has made way for something covering its screen, such as Mission Control or a
    /// full-screen app. A concealed island stays hidden and keeps its activities for when it returns.
    public let isConcealed: Bool
    /// The displayed activity that should stay expanded when the pointer leaves.
    public let pinnedActivityID: IslandActivity.ID?
    /// Explicit preview requests that have not yet won while the island is visible.
    package let pendingPreviewIDs: Set<IslandActivity.ID>
    /// What to give the island back to; `nil` unless an alert has taken it over.
    public let interruption: IslandInterruption?

    public init(
        mode: IslandMode,
        activities: [IslandActivity],
        isConcealed: Bool = false,
        pinnedActivityID: IslandActivity.ID? = nil,
        interruption: IslandInterruption? = nil
    ) {
        self.init(mode: mode, activities: activities, isConcealed: isConcealed,
                  pinnedActivityID: pinnedActivityID, pendingPreviewIDs: [], interruption: interruption)
    }

    package init(
        mode: IslandMode, activities: [IslandActivity], isConcealed: Bool = false,
        pinnedActivityID: IslandActivity.ID? = nil, pendingPreviewIDs: Set<IslandActivity.ID>,
        interruption: IslandInterruption? = nil
    ) {
        self.mode = mode
        self.activities = activities
        self.isConcealed = isConcealed
        self.pinnedActivityID = pinnedActivityID
        self.pendingPreviewIDs = pendingPreviewIDs
        self.interruption = interruption
    }

    /// Hidden, with no activities.
    public static let initial = IslandState(mode: .hidden, activities: [])
}

/// What observers of the island receive: its mode and the activity it shows.
public struct IslandSnapshot: Sendable, Equatable {
    public let mode: IslandMode
    public let displayedActivity: IslandActivity?

    public let isPointerInside: Bool
    /// Whether the island has made way for Mission Control or a full-screen app; it is hidden meanwhile.
    public let isConcealed: Bool

    public let pinnedActivityID: IslandActivity.ID?
    /// Advances when a visible Monitor presentation starts, ends, or is replaced.
    public let monitorPresentationRevision: UInt64
    /// The activity an alert has pushed into the droplet.
    public let asideActivity: IslandActivity?

    package var isExpandedMonitor: Bool {
        !isConcealed && mode == .expanded && displayedActivity?.kind == .monitor
    }

    public var isMonitorKeyboardEligible: Bool {
        isExpandedMonitor && pinnedActivityID != nil && displayedActivity?.id == pinnedActivityID
    }

    public init(
        mode: IslandMode,
        displayedActivity: IslandActivity?,
        isPointerInside: Bool = false,
        isConcealed: Bool = false,
        pinnedActivityID: IslandActivity.ID? = nil,
        monitorPresentationRevision: UInt64 = 0,
        asideActivity: IslandActivity? = nil
    ) {
        self.isPointerInside = isPointerInside
        self.mode = mode
        self.displayedActivity = displayedActivity
        self.isConcealed = isConcealed
        self.pinnedActivityID = pinnedActivityID
        self.monitorPresentationRevision = monitorPresentationRevision
        self.asideActivity = asideActivity
    }
}

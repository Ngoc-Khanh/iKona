import CoreGraphics

/// Island dimensions in points. Starting values, tuned during manual testing.
public nonisolated enum IslandMetrics {
    /// Room for compact content on each side of the notch.
    public static let compactSideWidth: CGFloat = 38
    public static let floatingCompactSize = CGSize(width: 200, height: 32)
    /// The expanded island is the notch plus this growth, but never smaller than `minimumExpandedSize`.
    public static let expandedGrowth = CGSize(width: 160, height: 140)
    /// The expanded island's smallest size, also used on a screen without a notch.
    public static let minimumExpandedSize = CGSize(width: 340, height: 176)
    /// How much larger than the notch the island's body rests when it shows nothing (total width and
    /// height). Zero matches the notch exactly; the outline's ears still flare out beyond it.
    public static let restingPadding = CGSize(width: 0, height: 0)
    /// Gap between the top of a screen without a notch and the floating island.
    public static let floatingTopInset: CGFloat = 6
    /// Extra panel room beside and below the expanded island, so the spring overshoot is not clipped.
    public static let overshootMargin: CGFloat = 24
    /// How far the Default backdrop's blur reaches beside and below the expanded island. The panel
    /// keeps this much room, or the backdrop would end in a hard edge.
    public static let backdropOutset: CGFloat = 40
    /// Panel room always kept on each side of the compact island for what hangs beside it. Monitor's two droplets
    /// reach 195 pt with overshoot; making room only when they appear would move the window under the island.
    public static let adornmentReserve: CGFloat = 200
    /// Extra panel room below the expanded island for the stretch of a pull.
    public static let pullReserve: CGFloat = 10
    /// How long the hide animation runs before the panel is ordered out.
    public static let hideDelay: Duration = .milliseconds(500)
}

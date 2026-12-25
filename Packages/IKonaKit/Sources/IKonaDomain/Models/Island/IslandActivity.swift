import Foundation

/// Something a feature wants to show on the island, such as a running countdown or the playing track.
public struct IslandActivity: Sendable, Equatable, Identifiable {
    /// Stable identifier chosen by the publishing feature; presenting the same id again updates it.
    public let id: String
    /// Selects the content provider that draws this activity.
    public let kind: IslandActivityKind
    public let priority: ActivityPriority
    public let startedAt: Date
    /// The compact content shows something of its own while its left or right side is pointed at, so
    /// resting there does not open the island; a click still does.
    public let holdsSideHover: Bool
    /// When presented on top, opens compact, even over an expanded island; a click pins it open.
    public let prefersInteractivePreview: Bool
    /// `nil` for a standing activity or a HUD.
    public let alertStyle: IslandAlertStyle?

    public init(
        id: String,
        kind: IslandActivityKind,
        priority: ActivityPriority,
        startedAt: Date,
        holdsSideHover: Bool = false,
        prefersInteractivePreview: Bool = false,
        alertStyle: IslandAlertStyle? = nil
    ) {
        self.id = id
        self.kind = kind
        self.priority = priority
        self.startedAt = startedAt
        self.holdsSideHover = holdsSideHover
        self.prefersInteractivePreview = prefersInteractivePreview
        self.alertStyle = alertStyle
    }
}

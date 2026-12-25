import IKonaDomain
import SwiftUI

/// Actions island content may trigger. Closures, so providers hold no use cases.
public struct IslandContentActions {
    public let dismiss: () -> Void

    public let pin: () -> Void
    public let isPinned: Bool

    public init(dismiss: @escaping () -> Void, pin: @escaping () -> Void = {}, isPinned: Bool = false) {
        self.dismiss = dismiss
        self.pin = pin
        self.isPinned = isPinned
    }
}

/// Draws the activities of one kind. Each feature implements one in its Presentation folder; the
/// Composition Root registers it in `IslandContentRegistry`.
public protocol IslandContentProvider {
    var kind: IslandActivityKind { get }

    /// Compact content left of the notch.
    func compactLeading(for activity: IslandActivity) -> AnyView

    /// Compact content right of the notch.
    func compactTrailing(for activity: IslandActivity) -> AnyView

    /// Extra compact room the host should open into alongside the rest of the card. Return `.zero`
    /// if no room is needed or `nil` while the entry state for this activity is still arriving.
    /// Short peeks that change while the card is visible use `islandCompactExtent(_:)` instead.
    func compactEntryExtent(for activity: IslandActivity) -> IslandCompactExtent?

    /// Width of the wider compact side, without the room asked for through an extent. A screen without a
    /// notch sizes the pill from it and keeps 24 pt between the sides; beside a notch it is not used.
    func compactContentWidth(for activity: IslandActivity) -> CGFloat

    /// Compact content below the leading and trailing content, in the room the provider requests.
    /// Empty by default.
    func compactBottom(for activity: IslandActivity) -> AnyView

    /// Decorative feedback anchored to an outside edge of the compact body. It may draw beyond
    /// the outline, but does not change the body, backdrop, or hit region. Empty by default.
    func compactAdornment(for activity: IslandActivity, edge: HorizontalEdge) -> AnyView

    /// Maximum unscaled reach beyond the compact edge for a decorative adornment (horizontal only).
    func compactAdornmentOutset(for activity: IslandActivity) -> IslandCompactExtent

    /// The round badge drawn in the droplet beside the island while an alert has pushed `activity`
    /// aside. `nil`, the default, shows no droplet. About 28 pt; it observes its own state.
    func asideBadge(for activity: IslandActivity) -> AnyView?

    /// The full, interactive content.
    func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView

    /// How far the expanded island grows from the compact island for this activity, or `nil` (the
    /// default) for the screen's standard expanded size. For content that needs less than the standard
    /// size, such as a single status card; the host keeps the result within the standard size.
    func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent?

    /// Opts in to an absolute expanded body size, bounded by the host to the selected screen.
    /// A non-`nil` request takes precedence over `expandedExtent(for:)`.
    func preferredExpandedSize(for activity: IslandActivity) -> IslandSize?

    /// Whether `expanded` lays itself out around the notch, using the space beside it. When `false`
    /// (the default) the island places the expanded content below the notch.
    var expandedContentSurroundsNotch: Bool { get }

    /// Elements of the compact and expanded content that the host draws once and moves between the two,
    /// each placed with an `IslandSharedElementSlot`. None by default.
    var sharedElements: [IslandSharedElement] { get }

    /// Draws one of `sharedElements`; its mode, size and corner radius come from the environment.
    func sharedElement(_ element: IslandSharedElement) -> AnyView
}

public extension IslandContentProvider {
    func compactEntryExtent(for activity: IslandActivity) -> IslandCompactExtent? { .zero }

    func compactContentWidth(for activity: IslandActivity) -> CGFloat { IslandWidgetSwap.defaultContentWidth }

    func compactBottom(for activity: IslandActivity) -> AnyView {
        AnyView(EmptyView())
    }

    func compactAdornment(for activity: IslandActivity, edge: HorizontalEdge) -> AnyView {
        AnyView(EmptyView())
    }

    func compactAdornmentOutset(for activity: IslandActivity) -> IslandCompactExtent { .zero }

    func asideBadge(for activity: IslandActivity) -> AnyView? { nil }

    func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent? { nil }

    func preferredExpandedSize(for activity: IslandActivity) -> IslandSize? { nil }

    var expandedContentSurroundsNotch: Bool { false }

    var sharedElements: [IslandSharedElement] { [] }

    func sharedElement(_ element: IslandSharedElement) -> AnyView {
        AnyView(EmptyView())
    }
}

/// What the expanded island shows when no activity is displayed: hovering the island resting behind
/// the notch opens it. The content gets the whole expanded island and lays itself out around the notch.
/// One feature implements it; the Composition Root registers it in `IslandContentRegistry`.
public protocol IslandHomeContentProvider {
    /// The kind of activity whose expanded content is this home content, or `nil` (the default). While
    /// such an activity is displayed the expanded island keeps showing the home content, so it stays in
    /// place when the activity appears or leaves instead of swapping for an identical view.
    var expandedActivityKind: IslandActivityKind? { get }

    func home() -> AnyView
}

public extension IslandHomeContentProvider {
    var expandedActivityKind: IslandActivityKind? { nil }
}

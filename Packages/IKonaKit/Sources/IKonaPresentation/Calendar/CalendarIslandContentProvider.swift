import IKonaDomain
import SwiftUI

/// Draws the calendar: the next event in the compact island, an alert shortly before it, and the month, which
/// is also the page a pull on the open island switches to.
public struct CalendarIslandContentProvider: IslandContentProvider, IslandPullPageProvider {
    private let viewModel: CalendarViewModel
    private let pageViewModel: CalendarPageViewModel

    public init(viewModel: CalendarViewModel, pageViewModel: CalendarPageViewModel) {
        self.viewModel = viewModel
        self.pageViewModel = pageViewModel
    }

    public var kind: IslandActivityKind { .calendar }
    public var pullPageActivityKind: IslandActivityKind { .calendar }
    public var isPullPageAvailable: Bool { viewModel.isEnabled }

    public func pullPage() -> AnyView { AnyView(CalendarPageView(viewModel: pageViewModel)) }

    public func compactLeading(for activity: IslandActivity) -> AnyView { compact(activity, edge: .leading) }

    public func compactTrailing(for activity: IslandActivity) -> AnyView { compact(activity, edge: .trailing) }

    /// The date tile, or "59′".
    public func compactContentWidth(for activity: IslandActivity) -> CGFloat { 20 }

    public func compactBottom(for activity: IslandActivity) -> AnyView {
        activity.alertStyle == nil ? AnyView(CalendarPeekView(viewModel: viewModel)) : AnyView(EmptyView())
    }

    /// Waits for the event, so the island opens to it once.
    public func compactEntryExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        guard activity.alertStyle == nil else { return .zero }
        return viewModel.upcoming?.event == nil ? nil : .zero
    }

    public func asideBadge(for activity: IslandActivity) -> AnyView? {
        AnyView(CalendarAsideBadge(viewModel: viewModel))
    }

    public func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        guard activity.alertStyle != nil else { return nil }
        let metrics = CalendarAlertView.Metrics.self
        return IslandCompactExtent(leading: metrics.sideRoom, trailing: metrics.sideRoom, bottom: metrics.height)
    }

    /// The month uses the space beside the notch; the alert keeps itself below it.
    public var expandedContentSurroundsNotch: Bool { true }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        guard activity.alertStyle != nil else { return pullPage() }
        return AnyView(CalendarAlertView(viewModel: viewModel, activityID: activity.id, close: actions.dismiss))
    }

    private func compact(_ activity: IslandActivity, edge: HorizontalEdge) -> AnyView {
        guard activity.alertStyle == nil else { return AnyView(EmptyView()) }
        return AnyView(CalendarCompactView(viewModel: viewModel, edge: edge))
    }
}

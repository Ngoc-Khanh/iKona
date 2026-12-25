import IKonaDomain
import SwiftUI

/// Registers the battery alerts with the Island host: a card that opens by itself, and a compact notice of
/// the time to full that a click or a resting pointer opens into the card.
public struct BatteryIslandContentProvider: IslandContentProvider {
    private let viewModel: BatteryViewModel

    public init(viewModel: BatteryViewModel) {
        self.viewModel = viewModel
    }

    public var kind: IslandActivityKind { .battery }

    public func compactLeading(for activity: IslandActivity) -> AnyView { compact(activity, edge: .leading) }

    public func compactTrailing(for activity: IslandActivity) -> AnyView { compact(activity, edge: .trailing) }

    /// Only the compact notice needs room; it waits for its snapshot so the island opens to it once.
    public func compactEntryExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        guard activity.alertStyle == .compact else { return .zero }
        guard viewModel.snapshot?.activityID == activity.id else { return nil }
        return IslandCompactExtent(leading: BatteryCompactMetrics.sideRoom, trailing: BatteryCompactMetrics.sideRoom)
    }

    public func compactContentWidth(for activity: IslandActivity) -> CGFloat { BatteryCompactMetrics.pillContentWidth }

    public func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        let metrics = BatteryCardView.Metrics.self
        // Wider for a compact notice, so a click on its content stays inside the card it opens. The host caps
        // the card at notch + 160, which leaves 12 pt of the notice's blank margin outside on each side.
        let sideRoom = activity.alertStyle == .compact ? BatteryCompactMetrics.sideRoom : metrics.sideRoom
        return IslandCompactExtent(leading: sideRoom, trailing: sideRoom, bottom: metrics.height)
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(BatteryCardView(viewModel: viewModel, activityID: activity.id, close: actions.dismiss))
    }

    private func compact(_ activity: IslandActivity, edge: HorizontalEdge) -> AnyView {
        guard activity.alertStyle == .compact else { return AnyView(EmptyView()) }
        return AnyView(BatteryCompactContent(viewModel: viewModel, activityID: activity.id, edge: edge))
    }
}

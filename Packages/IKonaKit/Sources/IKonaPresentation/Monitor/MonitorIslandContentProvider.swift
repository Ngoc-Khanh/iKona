import IKonaDomain
import SwiftUI

public struct MonitorIslandContentProvider: IslandContentProvider {
    public let kind = IslandActivityKind.monitor
    private let viewModel: MonitorViewModel

    public init(viewModel: MonitorViewModel) { self.viewModel = viewModel }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(MonitorCompactContent(viewModel: viewModel, edge: .leading))
    }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(MonitorCompactContent(viewModel: viewModel, edge: .trailing))
    }

    public func compactEntryExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        IslandCompactExtent(leading: 42, trailing: 37)
    }

    /// The icon and the longest title, "Giám sát", beyond the 42 pt of room.
    public func compactContentWidth(for activity: IslandActivity) -> CGFloat { 35 }

    public func compactAdornmentOutset(for activity: IslandActivity) -> IslandCompactExtent {
        IslandCompactExtent(leading: 106)
    }

    public func compactAdornment(for activity: IslandActivity, edge: HorizontalEdge) -> AnyView {
        edge == .leading ? AnyView(MonitorCompactAdornments(viewModel: viewModel)) : AnyView(EmptyView())
    }

    public func asideBadge(for activity: IslandActivity) -> AnyView? {
        AnyView(MonitorAsideBadge(viewModel: viewModel))
    }

    public func preferredExpandedSize(for activity: IslandActivity) -> IslandSize? {
        IslandSize(width: 480, height: 200)
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(MonitorExpandedView(viewModel: viewModel, actions: actions))
    }
}

import IKonaApplication
import IKonaDomain
import SwiftUI

/// Draws the Claude Usage activities from one shared ViewModel.
public struct ClaudeUsageIslandContentProvider: IslandContentProvider {
    private let viewModel: ClaudeUsageViewModel

    public init(viewModel: ClaudeUsageViewModel) {
        self.viewModel = viewModel
    }

    public var kind: IslandActivityKind { .claudeUsage }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(ClaudeUsageCompactView(viewModel: viewModel, side: .leading))
    }

    public func compactBottom(for activity: IslandActivity) -> AnyView {
        AnyView(ClaudeUsageHoverRow(viewModel: viewModel))
    }

    /// The mascot.
    public func compactContentWidth(for activity: IslandActivity) -> CGFloat { 21 }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(ClaudeUsageCompactView(viewModel: viewModel, side: .trailing))
    }

    public func asideBadge(for activity: IslandActivity) -> AnyView? {
        AnyView(ClaudeUsageAsideBadge(viewModel: viewModel))
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(ClaudeUsageExpandedView(viewModel: viewModel))
    }
}

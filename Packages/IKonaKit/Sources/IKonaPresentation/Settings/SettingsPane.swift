import SwiftUI

/// One pane of the Settings window. Each feature supplies its own pane view; the app lists the panes,
/// so the window never references another feature's types.
public struct SettingsPane: Identifiable {
    public let id: String
    /// Already localized by the pane's feature.
    public let title: String
    public let icon: SettingsIcon
    /// The colour of the pane's tile in the sidebar.
    public let tint: Color
    public let group: SettingsPaneGroup
    /// What the sidebar says about the feature now.
    public let status: @MainActor () -> SettingsPaneStatus?
    /// Follows what the pane shows until cancelled. The window runs it for every pane while it is open, so
    /// a status is right before its pane is opened; a pane does not observe the same things itself.
    public let follow: @MainActor () async -> Void
    public let content: AnyView

    public init(
        id: String, title: String, icon: SettingsIcon, tint: Color, group: SettingsPaneGroup,
        status: @escaping @MainActor () -> SettingsPaneStatus? = { nil },
        follow: @escaping @MainActor () async -> Void = {},
        @ViewBuilder content: () -> some View
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.tint = tint
        self.group = group
        self.status = status
        self.follow = follow
        self.content = AnyView(content())
    }
}

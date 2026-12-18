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
    /// A tag beside the name in the sidebar; `nil` for a pane that is simply there.
    public let badge: SettingsPaneBadge?
    public let content: AnyView

    public init(
        id: String, title: String, icon: SettingsIcon, tint: Color, group: SettingsPaneGroup,
        badge: SettingsPaneBadge? = nil, @ViewBuilder content: () -> some View
    ) {
        self.id = id
        self.title = title
        self.icon = icon
        self.tint = tint
        self.group = group
        self.badge = badge
        self.content = AnyView(content())
    }
}

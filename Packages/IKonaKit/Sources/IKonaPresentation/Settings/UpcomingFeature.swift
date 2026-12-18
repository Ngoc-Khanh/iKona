import SwiftUI

/// A feature this build announces but does not include yet. The free build lists these in the Settings
/// sidebar with a "Soon" badge; each id matches the pane that brings the feature, so the sidebar keeps its
/// order and a stored selection carries over when the feature arrives.
public struct UpcomingFeature: Identifiable, Sendable {
    public let id: String
    /// Already localized.
    public let title: String
    public let icon: SettingsIcon
    public let tint: Color
    public let group: SettingsPaneGroup
    /// One sentence on what the feature does. It promises nothing about price or date.
    public let summary: String

    /// The announced features, in no particular order; the app sorts the sidebar.
    public static var all: [UpcomingFeature] {
        [
            UpcomingFeature(
                id: "claude", title: "Claude", icon: .symbol("gauge.with.dots.needle.67percent"),
                tint: Color(white: 0.14), group: .activities,
                summary: String(localized: "Your Claude Code session and weekly limits at a glance.", bundle: .module)
            ),
            UpcomingFeature(
                id: "airPods", title: "AirPods", icon: .symbol("airpodspro"), tint: .blue, group: .activities,
                summary: String(localized: "A card with battery levels when your AirPods connect.", bundle: .module)
            ),
            UpcomingFeature(
                id: "display", title: String(localized: "Display", bundle: .module), icon: .symbol("sun.max.fill"),
                tint: .blue, group: .systemKeys,
                summary: String(
                    localized: "Brightness on the island when you press the brightness keys.", bundle: .module
                )
            ),
            UpcomingFeature(
                id: "sound", title: String(localized: "Sound", bundle: .module),
                icon: .symbol("speaker.wave.2.fill"), tint: .red, group: .systemKeys,
                summary: String(localized: "Volume on the island when you press the volume keys.", bundle: .module)
            ),
        ]
    }
}

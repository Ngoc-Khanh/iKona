import SwiftUI

/// The stage at the top of a Settings pane: a faint panel with a menu-bar strip and the island at its top
/// centre, where it sits on screen. It is as tall as its island needs. A feature that is off shows it faded
/// and without colour.
public struct SettingsPreviewStage<Island: View>: View {
    private let isActive: Bool
    private let island: Island

    public init(isActive: Bool = true, @ViewBuilder island: () -> Island) {
        self.isActive = isActive
        self.island = island()
    }

    public var body: some View {
        let outline = RoundedRectangle(cornerRadius: SettingsSurface.panelRadius, style: .continuous)
        island
            .saturation(isActive ? 1 : 0)
            .opacity(isActive ? 1 : 0.45)
            .padding(.bottom, SettingsIslandMetrics.stageClearance)
            .frame(maxWidth: .infinity, minHeight: SettingsIslandMetrics.stageMinHeight, alignment: .top)
            // Under a taller pane's island on its way to this one's shape, so that is not cut off flat.
            .mask(alignment: .top) { Rectangle().padding(.bottom, -SettingsIslandMetrics.morphOverflow) }
            .background {
                ZStack(alignment: .top) {
                    SettingsSurface.fill
                    SettingsSurface.fill.frame(height: SettingsIslandMetrics.notchHeight)
                }
                .clipShape(outline)
                .overlay { outline.strokeBorder(SettingsSurface.edge) }
            }
            .animation(.easeInOut(duration: 0.2), value: isActive)
            .accessibilityHidden(true)
    }
}

/// The scaled-down notch the Settings previews draw around.
enum SettingsIslandMetrics {
    static let notchWidth: CGFloat = 150
    static let notchHeight: CGFloat = 30
    /// Clear room between compact content and the notch, as on screen.
    static let notchClearance: CGFloat = 6
    static let outerInset: CGFloat = 10
    /// Room below the island on its stage.
    static let stageClearance: CGFloat = 24
    static let stageMinHeight: CGFloat = 62
    /// How far an island may reach below its stage while it changes shape.
    static let morphOverflow: CGFloat = 80
}

#Preview {
    VStack(spacing: 16) {
        SettingsPreviewStage { SettingsCompactIsland { Image(systemName: "music.note") } trailing: { Text(verbatim: "42%") } }
        SettingsPreviewStage(isActive: false) { SettingsCompactIsland { Image(systemName: "lock.fill") } trailing: { EmptyView() } }
    }
    .padding()
    .frame(width: 480)
}

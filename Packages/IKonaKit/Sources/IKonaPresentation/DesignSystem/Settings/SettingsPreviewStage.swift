import SwiftUI

/// A small stage at the top of a Settings pane: a dimmed wallpaper with a menu-bar strip and the island at
/// its top centre, where it sits on screen. A feature that is off shows it faded and without colour.
public struct SettingsPreviewStage<Island: View>: View {
    public static var defaultHeight: CGFloat { 112 }

    private let isActive: Bool
    private let height: CGFloat
    private let island: Island

    public init(isActive: Bool = true, height: CGFloat = Self.defaultHeight, @ViewBuilder island: () -> Island) {
        self.isActive = isActive
        self.height = height
        self.island = island()
    }

    private static var wallpaper: LinearGradient {
        LinearGradient(
            colors: [
                Color(hue: 0.62, saturation: 0.55, brightness: 0.42),
                Color(hue: 0.76, saturation: 0.42, brightness: 0.40),
                Color(hue: 0.05, saturation: 0.50, brightness: 0.55),
            ],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    public var body: some View {
        let outline = RoundedRectangle(cornerRadius: 12, style: .continuous)
        ZStack(alignment: .top) {
            Self.wallpaper
            Rectangle()
                .fill(.white.opacity(0.10))
                .frame(height: SettingsIslandMetrics.notchHeight)
            island
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(outline)
        .overlay { outline.strokeBorder(.separator) }
        .saturation(isActive ? 1 : 0)
        .opacity(isActive ? 1 : 0.55)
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
}

#Preview {
    VStack(spacing: 16) {
        SettingsPreviewStage { SettingsCompactIsland { Image(systemName: "music.note") } trailing: { Text(verbatim: "42%") } }
        SettingsPreviewStage(isActive: false) { SettingsCompactIsland { Image(systemName: "lock.fill") } trailing: { EmptyView() } }
    }
    .padding()
    .frame(width: 480)
}

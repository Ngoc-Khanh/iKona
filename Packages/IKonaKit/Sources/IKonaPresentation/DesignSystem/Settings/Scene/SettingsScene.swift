import SwiftUI

/// The wallpaper behind a picture in Settings.
public enum SettingsSceneWallpaper: Sendable {
    /// Quiet, so the option stands out.
    case calm
    /// Colourful, for options about seeing through the island.
    case vivid

    var gradient: LinearGradient {
        let colors: [Color] = switch self {
        case .calm: [Color(red: 0.42, green: 0.53, blue: 0.80), Color(red: 0.58, green: 0.50, blue: 0.78)]
        case .vivid: [.indigo, .purple, .orange]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// The size the pictures are drawn at.
enum SettingsSceneMetrics {
    static let size = CGSize(width: 96, height: 60)
}

/// A small picture of what an option does: a screen's top edge with whatever the option changes on it. The
/// wallpaper fills the width it is given; the drawing keeps to 96 × 60 pt at its centre. VoiceOver skips it, so
/// the option's text must be enough by itself.
public struct SettingsScene<Content: View>: View {
    private let wallpaper: SettingsSceneWallpaper
    private let alignment: Alignment
    private let content: Content

    public init(
        _ wallpaper: SettingsSceneWallpaper = .calm, alignment: Alignment = .top, @ViewBuilder content: () -> Content
    ) {
        self.wallpaper = wallpaper
        self.alignment = alignment
        self.content = content()
    }

    public var body: some View {
        ZStack(alignment: alignment) { content }
            .foregroundStyle(.white)
            .frame(width: SettingsSceneMetrics.size.width, height: SettingsSceneMetrics.size.height, alignment: alignment)
            .frame(maxWidth: .infinity)
            .background { wallpaper.gradient.saturation(0.8) }
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        SettingsScene { SettingsSceneIsland(width: 70, height: 34) { SettingsSceneCover() } }
        SettingsScene(.vivid) { SettingsSceneIsland(width: 70, height: 34) }
        SettingsScene(alignment: .center) { SettingsSceneKey("⌘C") }
    }
    .padding()
}

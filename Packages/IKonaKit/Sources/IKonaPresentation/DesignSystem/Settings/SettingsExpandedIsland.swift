import SwiftUI

/// A miniature open island for a Settings preview, drawn below the notch with the chosen surface.
struct SettingsExpandedIsland<Content: View>: View {
    private static var size: CGSize { CGSize(width: 300, height: 104) }

    private let surface: SettingsIslandSurface
    private let content: Content

    init(surface: SettingsIslandSurface, @ViewBuilder content: () -> Content) {
        self.surface = surface
        self.content = content()
    }

    var body: some View {
        let outline = IslandShape(topCornerRadius: 14, bottomCornerRadius: 26)
        content
            .padding(.top, SettingsIslandMetrics.notchHeight)
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
            .frame(width: Self.size.width, height: Self.size.height, alignment: .top)
            .foregroundStyle(.white)
            .settingsIslandContent()
            .background { SettingsIslandFill(surface: surface, outline: outline).settingsIslandOutline() }
            .animation(.easeInOut(duration: 0.25), value: surface)
    }
}

#Preview {
    HStack(spacing: 16) {
        ForEach(SettingsIslandSurface.allCases, id: \.self) { surface in
            SettingsPreviewStage {
                SettingsExpandedIsland(surface: surface) { Text(verbatim: "Now Playing") }
            }
            .frame(width: 320)
        }
    }
    .padding()
}

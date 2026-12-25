import SwiftUI

/// How a Settings picture fills the open island, as the island's appearance setting chooses.
enum SettingsIslandSurface: Sendable, Hashable, CaseIterable {
    /// Solid black with a drop shadow.
    case solid
    /// Fades towards the bottom so the wallpaper shows through.
    case clear
    /// Like `clear`, over a blur of the wallpaper.
    case glass
}

/// The open island's body in one of its surfaces, drawn with the island's own tint and rim.
struct SettingsIslandFill<Outline: Shape>: View {
    let surface: SettingsIslandSurface
    let outline: Outline

    var body: some View {
        ZStack {
            if surface == .glass {
                Rectangle().fill(.ultraThinMaterial).clipShape(outline)
            }
            IslandBackground(
                outline: outline, progress: 1, translucency: surface == .solid ? 0 : 1,
                showsLiquidGlass: surface != .solid
            )
        }
    }
}

#Preview {
    HStack(spacing: 24) {
        ForEach(SettingsIslandSurface.allCases, id: \.self) { surface in
            SettingsIslandFill(surface: surface, outline: IslandShape(topCornerRadius: 14, bottomCornerRadius: 26))
                .frame(width: 160, height: 80)
        }
    }
    .padding(24)
    .background(LinearGradient(colors: [.indigo, .orange], startPoint: .top, endPoint: .bottom))
}

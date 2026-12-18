import SwiftUI

/// A white symbol, or a full-colour image, on a rounded coloured tile, as System Settings marks its panes.
struct SettingsIconTile: View {
    private let icon: SettingsIcon
    private let tint: Color
    private let size: CGFloat

    init(icon: SettingsIcon, tint: Color, size: CGFloat = 20) {
        self.icon = icon
        self.tint = tint
        self.size = size
    }

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
            .fill(tint.gradient)
            .frame(width: size, height: size)
            .overlay { glyph }
            .accessibilityHidden(true)
    }

    /// Fitted into a box inside the tile, so a wide symbol such as a battery never spills past its edges.
    @ViewBuilder private var glyph: some View {
        switch icon {
        case .symbol(let name):
            Image(systemName: name)
                .resizable()
                .fontWeight(.semibold)
                .scaledToFit()
                .foregroundStyle(.white)
                .frame(width: size * 0.62, height: size * 0.62)
        case .image(let resource):
            Image(resource)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.72, height: size * 0.72)
        }
    }
}

#Preview {
    HStack(spacing: 12) {
        SettingsIconTile(icon: .symbol("gearshape"), tint: .gray)
        SettingsIconTile(icon: .symbol("music.note"), tint: .pink)
        SettingsIconTile(icon: .symbol("battery.100percent"), tint: .green)
        SettingsIconTile(icon: .symbol("lock.fill"), tint: Color(white: 0.14))
        SettingsIconTile(icon: .symbol("battery.100percent"), tint: .green, size: 40)
        SettingsIconTile(icon: .symbol("lock.fill"), tint: Color(white: 0.14), size: 40)
    }
    .padding()
}

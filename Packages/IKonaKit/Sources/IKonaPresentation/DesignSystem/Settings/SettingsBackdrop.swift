import SwiftUI

/// The Settings window as one sheet of glass. The tint keeps text readable over any wallpaper, and the glass
/// stays clear when another window is in front. Reduce Transparency makes it a plain window.
struct SettingsBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if reduceTransparency {
            Rectangle().fill(.windowBackground)
        } else {
            Rectangle()
                .fill(.ultraThinMaterial.materialActiveAppearance(.active))
                .overlay { colorScheme == .dark ? Color.black.opacity(0.14) : Color.white.opacity(0.42) }
        }
    }
}

#Preview {
    ZStack {
        LinearGradient(colors: [.indigo, .purple, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        SettingsBackdrop()
        Text(verbatim: "Readable over a wallpaper")
    }
    .frame(width: 320, height: 160)
}

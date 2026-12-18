import SwiftUI

/// Draws the tint and rim from the island surface's current animation sample.
///
/// The outline cuts the gradients instead of being filled with them: SwiftUI fills a custom path with a
/// gradient in software, again on every frame of a resize, while a clipped gradient stays a layer that the
/// render server draws.
struct IslandBackground<Outline: Shape>: View {
    let outline: Outline
    /// How far the island has expanded; brings in the Default drop shadow.
    let progress: Double
    /// How far the Clear or Glass profile applies: expanding, or compact content with room below the notch.
    let translucency: Double
    let showsLiquidGlass: Bool

    /// How far the gradients reach past each side, so they also cover the ears the outline draws there.
    private static var earRoom: CGFloat { IslandShape.maximumTopCornerRadius }

    private static var glassRim: LinearGradient {
        LinearGradient(stops: [
            .init(color: .clear, location: 0.42),
            .init(color: .white.opacity(0.10), location: 0.76),
            .init(color: .white.opacity(0.38), location: 1),
        ], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        let glass = showsLiquidGlass ? translucency : 0
        IslandTint(glass: glass).gradient
            .padding(.horizontal, -Self.earRoom)
            .clipShape(outline)
            .shadow(color: .black.opacity(0.5 * progress * (1 - glass)), radius: 18, y: 6)
            .overlay {
                Self.glassRim
                    .padding(.horizontal, -Self.earRoom)
                    .mask { outline.stroke(lineWidth: 1) }
                    .clipShape(outline)
                    .opacity(glass)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

#Preview {
    IslandBackground(
        outline: RoundedRectangle(cornerRadius: 32), progress: 1, translucency: 1, showsLiquidGlass: true
    )
    .frame(width: 380, height: 178)
    .padding(24)
    .background(Color(hue: 0.06, saturation: 0.64, brightness: 0.70))
}

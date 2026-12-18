import SwiftUI

/// A drawn battery with a level fill. Charging uses a tinted track instead of an outline.
struct BatteryGlyph: View {
    struct Size {
        let body: CGSize
        let corner: CGFloat
        let inset: CGFloat
        let cap: CGSize

        static let compact = Size(body: CGSize(width: 21, height: 11), corner: 3, inset: 1.5, cap: CGSize(width: 1.5, height: 4))
        static let card = Size(body: CGSize(width: 34, height: 17), corner: 4.5, inset: 2, cap: CGSize(width: 2.5, height: 6))

        /// Body, the 1 pt gap and the cap.
        var width: CGFloat { body.width + 1 + cap.width }
    }

    let level: Double
    let tint: Color
    var size: Size = .compact
    var isCharging = false
    /// Fills up from empty when it is first visible, for the compact charging notice.
    var fillsOnAppear = false

    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasFilled = false

    var body: some View {
        let level = !fillsOnAppear || hasFilled || reduceMotion ? self.level : 0
        HStack(spacing: 1) {
            Group {
                if isCharging {
                    chargingBody(level: level)
                } else {
                    outlinedBody(level: level)
                }
            }
            .frame(width: size.body.width, height: size.body.height)
            UnevenRoundedRectangle(bottomTrailingRadius: size.cap.width, topTrailingRadius: size.cap.width)
                .fill(isCharging ? tint.opacity(0.4) : .white.opacity(0.4))
                .frame(width: size.cap.width, height: size.cap.height)
        }
        .onAppear { fillIfVisible(isVisible) }
        .onChange(of: isVisible) { _, visible in fillIfVisible(visible) }
        .accessibilityHidden(true)
    }

    private func chargingBody(level: Double) -> some View {
        let outline = RoundedRectangle(cornerRadius: size.corner, style: .continuous)
        return outline.fill(tint.opacity(0.25))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(tint)
                    .frame(width: max(size.body.width * level, 0))
            }
            .clipShape(outline)
    }

    private func outlinedBody(level: Double) -> some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: size.corner, style: .continuous)
                .strokeBorder(.white.opacity(0.4), lineWidth: 1)
            RoundedRectangle(cornerRadius: max(size.corner - size.inset, 1), style: .continuous)
                .fill(tint)
                .frame(width: max((size.body.width - size.inset * 2) * level, 0))
                .padding(size.inset)
        }
    }

    private func fillIfVisible(_ visible: Bool) {
        guard visible, fillsOnAppear, !hasFilled else { return }
        withAnimation(IslandAnimation.meterFill(reduceMotion: reduceMotion)) { hasFilled = true }
    }
}

#if DEBUG
#Preview("Battery glyph") {
    VStack(spacing: 12) {
        BatteryGlyph(level: 0.62, tint: .green, isCharging: true, fillsOnAppear: true)
        BatteryGlyph(level: 0.2, tint: .red)
        BatteryGlyph(level: 0.2, tint: .yellow, size: .card)
    }
    .padding()
    .background(.black)
}
#endif

import SwiftUI

/// The card's drawn battery: a dark body and cap with a bright fill for the level, and a bolt while charging.
struct BatteryGlyph: View {
    static let bodySize = CGSize(width: 36, height: 19)
    static let inset: CGFloat = 3

    let level: Double
    let fill: Color
    let shell: Color
    /// The colour that cuts the bolt out from the fill; `nil` draws no bolt.
    var boltOutline: Color?

    /// The level's share of the inside; a nearly empty battery keeps a sliver.
    static func fillWidth(level: Double) -> CGFloat {
        max((bodySize.width - inset * 2) * min(max(level, 0), 1), 2)
    }

    var body: some View {
        let width = Self.fillWidth(level: level)
        HStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(shell)
                .frame(width: Self.bodySize.width, height: Self.bodySize.height)
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: min(3.5, width / 2), style: .continuous)
                        .fill(fill)
                        .frame(width: width, height: Self.bodySize.height - Self.inset * 2)
                        .padding(.leading, Self.inset)
                }
                .overlay {
                    if let boltOutline {
                        // The wider stroke behind keeps the bolt readable over the fill and the body alike.
                        BoltShape()
                            .stroke(boltOutline, style: StrokeStyle(lineWidth: 3, lineJoin: .round))
                            .overlay(BoltShape().fill(.white))
                            .frame(width: 10, height: 15)
                    }
                }
            UnevenRoundedRectangle(bottomTrailingRadius: 3, topTrailingRadius: 3)
                .fill(shell)
                .frame(width: 3, height: 7)
        }
        .accessibilityHidden(true)
    }
}

nonisolated private struct BoltShape: Shape {
    func path(in rect: CGRect) -> Path {
        let corners: [(CGFloat, CGFloat)] = [(0.64, 0), (0.04, 0.57), (0.44, 0.57), (0.36, 1), (0.96, 0.43), (0.56, 0.43)]
        var path = Path()
        path.addLines(corners.map { CGPoint(x: rect.minX + rect.width * $0.0, y: rect.minY + rect.height * $0.1) })
        path.closeSubpath()
        return path
    }
}

#if DEBUG
#Preview("Battery glyph") {
    VStack(spacing: 12) {
        BatteryGlyph(level: 0.1, fill: .red, shell: .red.opacity(0.4))
        BatteryGlyph(level: 0.62, fill: .green, shell: .green.opacity(0.4), boltOutline: .black)
    }
    .padding()
    .background(.black)
}
#endif

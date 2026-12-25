import SwiftUI

/// The droplet badge's ring: a dim track and the value from twelve o'clock.
struct IslandProgressRing: View {
    private static let diameter: CGFloat = 28
    private static let lineWidth: CGFloat = 2.5

    /// `nil` when unknown: the track alone.
    let fraction: Double?
    let tint: Color

    var body: some View {
        ZStack {
            Circle().strokeBorder(.white.opacity(0.25), lineWidth: Self.lineWidth)
            if let fraction, fraction > 0 {
                Circle()
                    .inset(by: Self.lineWidth / 2)
                    .trim(from: 0, to: min(fraction, 1))
                    .stroke(tint, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: Self.diameter, height: Self.diameter)
    }
}

#if DEBUG
#Preview("Progress ring") {
    HStack(spacing: 12) {
        IslandProgressRing(fraction: nil, tint: .white)
        IslandProgressRing(fraction: 0.62, tint: .orange)
    }
    .padding()
    .background(.black)
}
#endif

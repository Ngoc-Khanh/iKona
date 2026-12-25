import SwiftUI

/// An original padlock drawn from a shackle and a body. Unlocking swings the shackle open about the leg on
/// `opening`'s side, so it can open away from the notch while the body stays still; with Reduce Motion the open shackle appears without the swing.
///
/// Proportions match a 13.5 pt medium-weight padlock glyph: a 10 × 8 pt body and a 7.3 pt shackle
/// drawn with a 1.3 pt stroke.
struct LockScreenLockIcon: View {
    /// The bounds of the closed padlock; the shackle swings outside them when open.
    static let size = CGSize(width: 10, height: 13.2)

    let isLocked: Bool
    var scale: CGFloat = 1
    var opening = HorizontalEdge.leading

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            LockScreenShackle(lineWidth: Metrics.shackleLineWidth)
                .fill(.white)
                .frame(width: Metrics.shackleWidth, height: Metrics.shackleHeight)
                .scaleEffect(x: isLocked ? 1 : -1, y: 1, anchor: opening == .leading ? .leading : .trailing)
                .offset(y: isLocked ? 0 : -Metrics.openLift)
            RoundedRectangle(cornerRadius: Metrics.bodyCornerRadius, style: .continuous)
                .fill(.white)
                .frame(width: Self.size.width, height: Metrics.bodyHeight)
                .padding(.top, Self.size.height - Metrics.bodyHeight)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .animation(reduceMotion ? nil : Self.swing, value: isLocked)
        .scaleEffect(scale)
        .frame(width: Self.size.width * scale, height: Self.size.height * scale)
        .accessibilityElement()
        .accessibilityLabel(isLocked ? Text("Locked", bundle: .module) : Text("Unlocked", bundle: .module))
    }

    static let swing = Animation.spring(duration: 0.5, bounce: 0.3)

    private enum Metrics {
        static let bodyHeight: CGFloat = 8
        static let bodyCornerRadius: CGFloat = 1.6
        static let shackleWidth: CGFloat = 7.3
        /// Reaches 2 pt into the body, so the standing leg stays in it while the shackle is lifted open.
        static let shackleHeight: CGFloat = 7.2
        static let shackleLineWidth: CGFloat = 1.3
        /// How far the open shackle rises out of the body.
        static let openLift: CGFloat = 1.5
    }
}

/// An arch whose legs run to the bottom of its frame: the outline of a continuous rounded rectangle,
/// cut off at the frame's bottom edge, so its shoulders are squarer than a half circle.
private nonisolated struct LockScreenShackle: Shape {
    let lineWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        let centerline = CGRect(
            x: rect.minX + lineWidth / 2,
            y: rect.minY + lineWidth / 2,
            width: rect.width - lineWidth,
            height: rect.height * 2
        )
        let cornerRadius = min(Self.cornerRadius, centerline.width / 2)
        return Path(roundedRect: centerline, cornerRadius: cornerRadius, style: .continuous)
            .strokedPath(StrokeStyle(lineWidth: lineWidth))
            .intersection(Path(rect))
    }

    private static let cornerRadius: CGFloat = 2.8
}

#if DEBUG
#Preview {
    HStack(spacing: 24) {
        LockScreenLockIcon(isLocked: true)
        LockScreenLockIcon(isLocked: false)
        LockScreenLockIcon(isLocked: true, scale: 2)
        LockScreenLockIcon(isLocked: false, scale: 2)
        LockScreenLockIcon(isLocked: false, scale: 2, opening: .trailing)
    }
    .padding(20)
    .background(.black)
}
#endif

import IKonaDomain
import SwiftUI

/// Classic ⏮/⏭ feedback: an ear as tall as the compact row that springs out of the body's outer edge
/// with the key's symbol. The row below keeps its width, so with the track peek open the island reads
/// as one block: the ears beside the notch, the title under it. Draw it at the edge with zero width;
/// the leading ear is mirrored.
struct MusicMediaKeyEar: View {
    /// How far the open ear reaches past the body.
    static let room: CGFloat = 36
    private static let maximumFilletRadius: CGFloat = 8

    let key: MediaKey
    let isShown: Bool
    let isPeekShown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The body's tint beside the ear, so Clear and Glass fade the ear with the body.
    @Environment(\.islandAdornmentTint) private var tint

    /// The concave bend into the body's side, which runs on below the ear only while the peek is open.
    static func filletRadius(width: CGFloat, isPeekShown: Bool) -> CGFloat {
        isPeekShown ? min(maximumFilletRadius, max(0, width)) : 0
    }

    var body: some View {
        let previous = key == .previousTrack
        // Reduce Motion fades a full ear in place instead of growing it.
        let width = isShown || reduceMotion ? Self.room : 0
        ZStack(alignment: .topLeading) {
            // One fill over the row's frame, so the gradient lines up with the body's and Clear or Glass
            // never doubles up where the ear and the fillet overlap.
            MusicMediaKeyEarOutline(
                width: width, filletRadius: Self.filletRadius(width: width, isPeekShown: isPeekShown)
            )
            .fill(tint.gradient)
            Image(systemName: previous ? "backward.end.fill" : "forward.end.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                // Mirrored back, so the leading symbol still reads ⏮.
                .scaleEffect(x: previous ? -1 : 1)
                .scaleEffect(isShown ? 1 : 0.6)
                .opacity(isShown ? 1 : 0)
                .frame(width: Self.room)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 0, alignment: .leading)
        .opacity(reduceMotion && !isShown ? 0 : 1)
        .animation(IslandAnimation.classicMediaKey(showing: isShown, reduceMotion: reduceMotion), value: isShown)
        // The fillet follows the peek's room below the island.
        .animation(IslandAnimation.compactExtentChange(
            from: IslandCompactExtent(bottom: isPeekShown ? 0 : 1),
            to: IslandCompactExtent(bottom: isPeekShown ? 1 : 0),
            reduceMotion: reduceMotion
        ), value: isPeekShown)
        .scaleEffect(x: previous ? -1 : 1)
    }
}

/// The ear's outline in a zero-width rect at the body's outer edge (x = 0, growing to +x), as tall as
/// the compact row. It uses the island's own outline, so its outer top flares into the screen edge and
/// its outer bottom is rounded like the compact island, and it reaches under the body so no seam shows.
nonisolated struct MusicMediaKeyEarShape: Shape {
    /// Far enough under the body that the ear's hidden inner corner clears the body's own bottom corner.
    private static let tuck: CGFloat = 20
    /// The compact island's corner radii (`IslandRootView`).
    private static let topCornerRadius: CGFloat = 6
    private static let bottomCornerRadius: CGFloat = 10

    var width: CGFloat

    var animatableData: CGFloat {
        get { width }
        set { width = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard width > 0.5, rect.height > 0 else { return Path() }
        let ear = CGRect(x: rect.minX - Self.tuck, y: rect.minY, width: Self.tuck + width, height: rect.height)
        return IslandShape(topCornerRadius: Self.topCornerRadius, bottomCornerRadius: Self.bottomCornerRadius)
            .path(in: ear)
    }
}

/// The ear and its fillet as one outline.
nonisolated struct MusicMediaKeyEarOutline: Shape {
    var width: CGFloat
    var filletRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(width, filletRadius) }
        set { (width, filletRadius) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        let ear = MusicMediaKeyEarShape(width: width).path(in: rect)
        let fillet = MusicMediaKeyFilletShape(radius: filletRadius).path(in: rect)
        return fillet.isEmpty ? ear : ear.union(fillet)
    }
}

/// The concave bend from the ear's bottom into the body's side below it, in the ear's coordinates.
nonisolated struct MusicMediaKeyFilletShape: Shape {
    var radius: CGFloat

    var animatableData: CGFloat {
        get { radius }
        set { radius = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard radius > 0.5 else { return Path() }
        let corner = CGPoint(x: rect.minX, y: rect.maxY)
        var path = Path()
        // Starts a point inside the ear, so the two fills overlap instead of meeting at a seam.
        path.move(to: CGPoint(x: corner.x - 1, y: corner.y - 1))
        path.addLine(to: CGPoint(x: corner.x + radius, y: corner.y - 1))
        path.addLine(to: CGPoint(x: corner.x + radius, y: corner.y))
        path.addQuadCurve(to: CGPoint(x: corner.x, y: corner.y + radius), control: corner)
        path.addLine(to: CGPoint(x: corner.x - 1, y: corner.y + radius))
        path.closeSubpath()
        return path
    }
}

import os
import SwiftUI

/// The island outline, modelled on the notch: a body whose bottom corners are rounded (continuous), and
/// two top "ears" that curve outward into the screen edge. Both radii animate.
///
/// The body fills the rect, so the rect is the island you see; the ears reach `topCornerRadius` beyond it
/// on each side, like the notch's own flare. The top radius is clamped to 24 pt and to the height left by
/// the bottom corners, the bottom radius to the height and to half the width.
public nonisolated struct IslandShape: Shape {
    static let maximumTopCornerRadius: CGFloat = 24
    /// The quarter of a continuous 2r × 2r rounded square that each ear cuts away, for r = 1, from the
    /// top of the square's edge to its side: (0, 0) → (1, 1), y down. SwiftUI draws this corner with
    /// these points at every radius.
    private static let earCurve: [(control1: CGPoint, control2: CGPoint, end: CGPoint)] = [
        (CGPoint(x: 0.04, y: 0), CGPoint(x: 0.18, y: 0), CGPoint(x: 0.368506, y: 0.074911)),
        (CGPoint(x: 0.627176, y: 0.169060), CGPoint(x: 0.830940, y: 0.372824), CGPoint(x: 0.925089, y: 0.631494)),
        (CGPoint(x: 1, y: 0.82), CGPoint(x: 1, y: 0.96), CGPoint(x: 1, y: 1)),
    ]
    /// The last outline joined with boolean operations, for shapes too short for `splicedOutline`. SwiftUI
    /// asks for it again on every frame something inside the island animates, and a `union` path is
    /// recomputed each time it is drawn.
    private static let lastOutline = OSAllocatedUnfairLock<(key: OutlineKey, path: Path)?>(initialState: nil)

    public var topCornerRadius: CGFloat
    public var bottomCornerRadius: CGFloat

    public init(topCornerRadius: CGFloat, bottomCornerRadius: CGFloat) {
        self.topCornerRadius = topCornerRadius
        self.bottomCornerRadius = bottomCornerRadius
    }

    public var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topCornerRadius, bottomCornerRadius) }
        set {
            topCornerRadius = newValue.first
            bottomCornerRadius = newValue.second
        }
    }

    public func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        let bottom = max(0, min(bottomCornerRadius, rect.height, rect.width / 2))
        let top = max(0, min(topCornerRadius, Self.maximumTopCornerRadius, rect.height - bottom))

        let body = UnevenRoundedRectangle(
            bottomLeadingRadius: bottom,
            bottomTrailingRadius: bottom,
            style: .continuous
        ).path(in: rect)
        guard top > 0 else { return body }
        if let outline = splicedOutline(body: body, rect: rect, top: top) { return outline }
        let key = OutlineKey(rect: rect, top: top, bottom: bottom)
        if let last = Self.lastOutline.withLock({ $0 }), last.key == key { return last.path }
        let joined = body
            .union(ear(cornerAt: CGPoint(x: rect.minX - top, y: rect.minY), radius: top, flipped: false))
            .union(ear(cornerAt: CGPoint(x: rect.maxX + top, y: rect.minY), radius: top, flipped: true))
        // Through `cgPath` the boolean operations run once, here.
        let outline = Path(joined.cgPath)
        Self.lastOutline.withLock { $0 = (key, outline) }
        return outline
    }

    /// Draws the ears into the body's own contour, which costs about as little as the body itself; joining
    /// paths with `union` took most of the island's CPU time while it animated. Returns `nil` unless both
    /// sides run straight for at least `top` below the top edge, where each ear meets the body.
    private func splicedOutline(body: Path, rect: CGRect, top: CGFloat) -> Path? {
        var elements: [Path.Element] = []
        body.forEach { elements.append($0) }
        let earBottom = rect.minY + top
        // The body starts on its right side, runs down, across the bottom and up the left side to the
        // top-left corner, then closes along the top edge.
        guard elements.count > 2, case .move(let start) = elements[0], abs(start.x - rect.maxX) < 0.001,
              case .line(let rightSideEnd) = elements[1], rightSideEnd.y >= earBottom,
              let leftCorner = elements.indices.dropFirst(2).first(where: {
                  guard case .line(let point) = elements[$0] else { return false }
                  return abs(point.x - rect.minX) < 0.001 && abs(point.y - rect.minY) < 0.001
              }),
              let leftSideStart = Self.endPoint(of: elements[leftCorner - 1]),
              abs(leftSideStart.x - rect.minX) < 0.001, leftSideStart.y >= earBottom else { return nil }

        var path = Path()
        path.move(to: CGPoint(x: rect.minX - top, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX + top, y: rect.minY))
        // Trailing ear: the curve mirrored, from the top edge down to the body's right side.
        let trailing = { (point: CGPoint) in CGPoint(x: rect.maxX + top - point.x * top, y: rect.minY + point.y * top) }
        for segment in Self.earCurve {
            path.addCurve(to: trailing(segment.end), control1: trailing(segment.control1), control2: trailing(segment.control2))
        }
        for element in elements[1..<leftCorner] { Self.add(element, to: &path) }
        path.addLine(to: CGPoint(x: rect.minX, y: earBottom))
        // Leading ear: the curve reversed, from the body's left side up to the top edge.
        let leading = { (point: CGPoint) in CGPoint(x: rect.minX - top + point.x * top, y: rect.minY + point.y * top) }
        let starts = [CGPoint.zero] + Self.earCurve.map(\.end)
        for (index, segment) in Self.earCurve.enumerated().reversed() {
            path.addCurve(to: leading(starts[index]), control1: leading(segment.control2), control2: leading(segment.control1))
        }
        path.closeSubpath()
        return path
    }

    private static func endPoint(of element: Path.Element) -> CGPoint? {
        switch element {
        case .move(let point), .line(let point): point
        case .quadCurve(let point, _), .curve(let point, _, _): point
        case .closeSubpath: nil
        }
    }

    private static func add(_ element: Path.Element, to path: inout Path) {
        switch element {
        case .move(let point): path.move(to: point)
        case .line(let point): path.addLine(to: point)
        case .quadCurve(let point, let control): path.addQuadCurve(to: point, control: control)
        case .curve(let point, let control1, let control2): path.addCurve(to: point, control1: control1, control2: control2)
        case .closeSubpath: path.closeSubpath()
        }
    }

    /// The square between the screen edge and the body, minus a continuous corner, so the fill bends from
    /// the top edge down into the body's side. `flipped` mirrors it for the trailing side.
    private func ear(cornerAt corner: CGPoint, radius: CGFloat, flipped: Bool) -> Path {
        let squareX = flipped ? corner.x - radius : corner.x
        let square = Path(CGRect(x: squareX, y: corner.y, width: radius, height: radius))
        let cutout = Path(
            roundedRect: CGRect(x: corner.x - radius, y: corner.y, width: 2 * radius, height: 2 * radius),
            cornerRadius: radius,
            style: .continuous
        )
        return square.subtracting(cutout)
    }
}

/// Everything an outline depends on.
private nonisolated struct OutlineKey: Equatable, Sendable {
    let rect: CGRect
    let top: CGFloat
    let bottom: CGFloat
}

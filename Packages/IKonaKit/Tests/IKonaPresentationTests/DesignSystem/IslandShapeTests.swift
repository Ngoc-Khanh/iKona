import IKonaPresentation
import SwiftUI
import Testing

@Suite("IslandShape")
struct IslandShapeTests {
    private let rect = CGRect(x: 0, y: 0, width: 200, height: 40)

    @Test("the body fills its rect and the ears reach outside it by the top radius")
    func bounds() {
        let path = IslandShape(topCornerRadius: 6, bottomCornerRadius: 10).path(in: rect)
        #expect(path.boundingRect == rect.insetBy(dx: -6, dy: 0))
        #expect(path.contains(CGPoint(x: 0.5, y: 20)))
        #expect(path.contains(CGPoint(x: 199.5, y: 20)))
    }

    @Test("the top corners flare outward into the screen edge")
    func ears() {
        let path = IslandShape(topCornerRadius: 8, bottomCornerRadius: 10).path(in: rect)
        #expect(path.contains(CGPoint(x: -1, y: 0.5)))
        #expect(!path.contains(CGPoint(x: -7, y: 7)))
        #expect(path.contains(CGPoint(x: 201, y: 0.5)))
        #expect(!path.contains(CGPoint(x: 207, y: 7)))
    }

    @Test("the bottom corners are rounded")
    func bottomCorners() {
        let path = IslandShape(topCornerRadius: 8, bottomCornerRadius: 10).path(in: rect)
        #expect(!path.contains(CGPoint(x: 1, y: 39.5)))
        #expect(!path.contains(CGPoint(x: 199, y: 39.5)))
        #expect(path.contains(CGPoint(x: 100, y: 39.5)))
    }

    @Test("zero radii give a plain rectangle")
    func plainRectangle() {
        let path = IslandShape(topCornerRadius: 0, bottomCornerRadius: 0).path(in: rect)
        #expect(path.contains(CGPoint(x: 0.5, y: 39.5)))
        #expect(path.contains(CGPoint(x: 199.5, y: 0.5)))
    }

    @Test("oversized radii are clamped: the ears to 24 pt, the bottom corners to the body")
    func clamped() {
        let path = IslandShape(topCornerRadius: 500, bottomCornerRadius: 500).path(in: rect)
        #expect(rect.insetBy(dx: -24, dy: 0).contains(path.boundingRect))
        #expect(path.contains(CGPoint(x: 100, y: 20)))
    }

    @Test("an empty rect gives an empty outline")
    func empty() {
        #expect(IslandShape(topCornerRadius: 6, bottomCornerRadius: 10).path(in: .zero).isEmpty)
    }

    @Test("an outline asked for again follows its current rect and radii")
    func reuse() {
        let shape = IslandShape(topCornerRadius: 6, bottomCornerRadius: 10)
        let wider = CGRect(x: 0, y: 0, width: 300, height: 40)
        let first = shape.path(in: rect)
        #expect(shape.path(in: wider).boundingRect == wider.insetBy(dx: -6, dy: 0))
        #expect(shape.path(in: rect) == first)
        let taller = IslandShape(topCornerRadius: 8, bottomCornerRadius: 10).path(in: rect)
        #expect(taller.boundingRect == rect.insetBy(dx: -8, dy: 0))
    }

    @Test("the outline covers the same area as the body joined with both ears", arguments: [
        (CGRect(x: 0, y: 0, width: 200, height: 40), 6.0, 10.0),
        (CGRect(x: 12.3, y: 0, width: 380, height: 178), 16.0, 32.0),
        (CGRect(x: -4, y: 2.5, width: 185.7, height: 37.2), 11.0, 18.0),
        (CGRect(x: 0, y: 0, width: 120, height: 32), 6.0, 18.0),
        (CGRect(x: 0, y: 0, width: 80, height: 40), 24.0, 40.0),
    ])
    func matchesJoinedOutline(rect: CGRect, top: CGFloat, bottom: CGFloat) {
        let outline = IslandShape(topCornerRadius: top, bottomCornerRadius: bottom).path(in: rect)
        let reference = Self.joinedOutline(in: rect, top: top, bottom: bottom)
        #expect(outline.boundingRect.insetBy(dx: -0.001, dy: -0.001).contains(reference.boundingRect))
        var mismatches: [CGPoint] = []
        for row in stride(from: rect.minY - 1, through: rect.maxY + 1, by: 0.37) {
            for column in stride(from: rect.minX - 26, through: rect.maxX + 26, by: 0.37) {
                let point = CGPoint(x: column, y: row)
                guard outline.contains(point) != reference.contains(point) else { continue }
                // Only points on the edge itself may differ, by rounding.
                let near = [(-0.01, 0.0), (0.01, 0.0), (0.0, -0.01), (0.0, 0.01)].map {
                    reference.contains(CGPoint(x: column + $0.0, y: row + $0.1))
                }
                if near.allSatisfy({ $0 == near[0] }) { mismatches.append(point) }
            }
        }
        #expect(mismatches.isEmpty, "differs at \(mismatches.prefix(5))")
    }

    /// The outline as the body plus two ears, each the square beside the body minus a continuous corner.
    private static func joinedOutline(in rect: CGRect, top requestedTop: CGFloat, bottom requestedBottom: CGFloat) -> Path {
        let bottom = max(0, min(requestedBottom, rect.height, rect.width / 2))
        let top = max(0, min(requestedTop, 24, rect.height - bottom))
        let body = UnevenRoundedRectangle(bottomLeadingRadius: bottom, bottomTrailingRadius: bottom, style: .continuous)
            .path(in: rect)
        func ear(squareX: CGFloat, cutoutX: CGFloat) -> Path {
            Path(CGRect(x: squareX, y: rect.minY, width: top, height: top)).subtracting(Path(
                roundedRect: CGRect(x: cutoutX, y: rect.minY, width: 2 * top, height: 2 * top),
                cornerRadius: top, style: .continuous
            ))
        }
        return body
            .union(ear(squareX: rect.minX - top, cutoutX: rect.minX - 2 * top))
            .union(ear(squareX: rect.maxX, cutoutX: rect.maxX))
    }
}

import CoreGraphics
@testable import IKonaPresentation
import Testing

@Suite("IslandCompactExtent")
struct IslandCompactExtentTests {
    @Test("requests from several views combine to the largest of each edge")
    func union() {
        let peek = IslandCompactExtent(bottom: 44)
        let key = IslandCompactExtent(leading: 38, bottom: 10)

        #expect(peek.union(key) == IslandCompactExtent(leading: 38, trailing: 0, bottom: 44))
        #expect(IslandCompactExtent.zero.union(peek) == peek)
    }

    @Test("side requests are limited to 0–120 points without changing the bottom")
    func clampedExtent() {
        let request = IslandCompactExtent(leading: 160, trailing: -10, bottom: 44)
        let clamped = IslandCompactExtent(leading: 120, trailing: 0, bottom: 44)

        #expect(request.clamped == clamped)
        #expect(clamped.clamped == clamped)
    }

    @Test("hover keeps the usual scale only when both body edges fit the compact reservation", arguments: [
        (296.0, 73.0, 54.5, 1.09),
        (296.0, 102.0, 54.5, 1.072),
        (336.0, 120.0, 120.0, 1.0),
        (336.0, 120.0, 0.0, 1.0),
        (336.0, 0.0, 120.0, 1.0),
        (336.0, 160.0, 0.0, 1.0),
    ])
    func limitedHorizontalScale(compactWidth: Double, leading: Double, trailing: Double, expected: Double) {
        let scale = IslandCompactExtent.limitedHorizontalScale(
            1.09, bodyWidth: CGFloat(compactWidth + leading + trailing),
            centerOffset: CGFloat((trailing - leading) / 2), compactWidth: CGFloat(compactWidth)
        )
        #expect(scale == CGFloat(expected))
    }

    @Test("an extent grows when any edge gets more room")
    func grows() {
        let peek = IslandCompactExtent(bottom: 44)

        #expect(peek.grows(from: .zero))
        #expect(!IslandCompactExtent.zero.grows(from: peek))
        #expect(IslandCompactExtent(leading: 38).grows(from: peek))
        #expect(!peek.grows(from: peek))
    }
}

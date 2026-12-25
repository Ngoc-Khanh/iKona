@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("IslandSurface aside droplet")
struct IslandSurfaceAsideTests {
    @Test("the click square sits on the droplet, past the body's right edge")
    func hitRect() {
        let rect = IslandSurface<Rectangle, EmptyView, EmptyView>.asideHitRect(
            surfaceWidth: 360, rowHeight: 38, inset: 0,
            transform: CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: -180, ty: 0)
        )
        #expect(abs(rect.midX - 207.6) < 0.01)
        #expect(abs(rect.midY - 19) < 0.01)
        #expect(abs(rect.width - 37.26) < 0.01)
    }

    @Test("on a 32 pt row the click square shrinks with the droplet and stays inside the row")
    func hitRectOnShortRow() {
        let rect = IslandSurface<Rectangle, EmptyView, EmptyView>.asideHitRect(
            surfaceWidth: 200, rowHeight: 32, inset: 0,
            transform: CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: -100, ty: 0)
        )
        #expect(abs(rect.midX - 123.24) < 0.01)
        #expect(abs(rect.width - 31.38) < 0.01)
        #expect(rect.minY >= 0)
        #expect(rect.maxY <= 32)
    }
}

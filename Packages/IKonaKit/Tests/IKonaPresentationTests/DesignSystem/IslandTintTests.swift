import AppKit
@testable import IKonaPresentation
import SwiftUI
import Testing

@Suite("IslandTint")
@MainActor
struct IslandTintTests {
    private static let rowHeight: CGFloat = 40

    /// A strip filled with `tint` on white, `rowHeight` tall, plus the room below it.
    private func render(_ tint: IslandTint, height: CGFloat) throws -> NSBitmapImageRep {
        let strip = Rectangle().fill(tint.gradient)
            .frame(width: 10, height: Self.rowHeight)
            .frame(width: 10, height: height, alignment: .top)
            .background(.white)
        return NSBitmapImageRep(cgImage: try #require(ImageRenderer(content: strip).cgImage))
    }

    private func brightness(_ image: NSBitmapImageRep, y: Int) throws -> CGFloat {
        try #require(image.colorAt(x: 5, y: y)?.usingColorSpace(.deviceRGB)).brightnessComponent
    }

    @Test("opaque is black all the way down")
    func opaque() throws {
        let image = try render(.opaque, height: Self.rowHeight)
        #expect(try brightness(image, y: 1) < 0.02)
        #expect(try brightness(image, y: 39) < 0.02)
    }

    @Test("a drawing over the top of a taller body sees only the top of the body's gradient")
    func reach() throws {
        // The row is the top half of the body: its bottom sits at the gradient's 0.5, still mostly black.
        let half = try render(IslandTint(glass: 1, reach: 2), height: Self.rowHeight)
        #expect(try brightness(half, y: 1) < 0.02)
        let bottom = try brightness(half, y: 39)
        #expect(bottom > 0.05 && bottom < 0.3)
        // Drawn as tall as the body, the same tint fades further.
        #expect(try brightness(render(IslandTint(glass: 1), height: Self.rowHeight), y: 39) > 0.6)
    }

    @Test("without the Clear or Glass profile the gradient stays black at any reach")
    func noGlass() throws {
        #expect(try brightness(render(IslandTint(glass: 0, reach: 2), height: Self.rowHeight), y: 39) < 0.02)
    }
}

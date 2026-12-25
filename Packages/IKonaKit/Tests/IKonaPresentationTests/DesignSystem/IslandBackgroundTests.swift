import AppKit
@testable import IKonaPresentation
import SwiftUI
import Testing

@Suite("IslandBackground")
@MainActor
struct IslandBackgroundTests {
    private static let size = CGSize(width: 260, height: 100)
    private static let body = CGSize(width: 200, height: 80)

    /// The background on white, its body centred at the top so both ears have room.
    private func render(radius: CGFloat, glass: Bool) throws -> NSBitmapImageRep {
        let background = IslandBackground(
            outline: IslandShape(topCornerRadius: radius, bottomCornerRadius: 20),
            progress: 1, translucency: glass ? 1 : 0, showsLiquidGlass: glass
        )
        .frame(width: Self.body.width, height: Self.body.height)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .top)
        .background(.white)
        return NSBitmapImageRep(cgImage: try #require(ImageRenderer(content: background).cgImage))
    }

    private func brightness(_ image: NSBitmapImageRep, x: Int, y: Int) throws -> CGFloat {
        try #require(image.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB)).brightnessComponent
    }

    @Test("the tint covers the ears beside the body, up to the largest", arguments: [
        (radius: CGFloat(6), glass: false), (16, true), (IslandShape.maximumTopCornerRadius, false),
        (IslandShape.maximumTopCornerRadius, true),
    ])
    func coversEars(radius: CGFloat, glass: Bool) throws {
        let image = try render(radius: radius, glass: glass)
        // The ear's thin outer end lies along the top edge; halfway out it is at least a point deep.
        let reach = Int(radius / 2)
        #expect(try brightness(image, x: 30 - reach, y: 0) < 0.3)
        #expect(try brightness(image, x: 229 + reach, y: 0) < 0.3)
    }

    @Test("Clear and Glass fade towards the bottom, the default stays black")
    func fades() throws {
        #expect(try brightness(render(radius: 16, glass: false), x: 130, y: 76) < 0.02)
        let glass = try render(radius: 16, glass: true)
        #expect(try brightness(glass, x: 130, y: 10) < 0.02)
        #expect(try brightness(glass, x: 130, y: 76) > 0.6)
    }

    @Test("nothing is tinted below an ear")
    func staysInsideOutline() throws {
        let image = try render(radius: 16, glass: true)
        #expect(try brightness(image, x: 16, y: 60) > 0.98)
    }
}

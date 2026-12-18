import AppKit
import SwiftUI
import Testing
@testable import IKonaPresentation

@MainActor
@Suite("IslandSurface")
struct IslandSurfaceTests {
    @Test("a compact adornment can draw beyond the outline with a clear gap")
    func detachedAdornment() throws {
        let surface = IslandSurface(
            outline: RoundedRectangle(cornerRadius: 10), width: 100, height: 38, compactWidth: 100, compactHeight: 38,
            horizontalScale: 1, verticalScale: 1, centerOffset: 0, expansion: 0,
            cardTranslucency: 0, showsLiquidGlass: false, onBackdropFrameChange: { _, _ in },
            adornment: {
                Color.clear.overlay(alignment: .trailing) {
                    Circle().fill(.black).frame(width: 24, height: 24).offset(x: 29)
                }
            }
        ) {
            Color.clear
        }
        let image = try #require(ImageRenderer(content: surface.frame(width: 160, height: 38)).cgImage)
        let row = try #require(CGContext(
            data: nil, width: 160, height: 1, bitsPerComponent: 8, bytesPerRow: 160,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ))
        row.draw(image, in: CGRect(x: 0, y: -19, width: 160, height: 38))
        let alpha = try #require(row.data).assumingMemoryBound(to: UInt8.self)

        #expect(alpha[125] == 255)
        #expect(alpha[132] == 0)
        #expect(alpha[147] == 255)
    }

    @Test("the adornment's tint matches the body beside it", arguments: [false, true])
    func adornmentTint(glass: Bool) throws {
        // A 38 pt compact row over a 44 pt peek row; the probe hangs off the right edge.
        let surface = IslandSurface(
            outline: Rectangle(), width: 100, height: 82, compactWidth: 100, compactHeight: 38,
            horizontalScale: 1, verticalScale: 1, centerOffset: 0, expansion: 0,
            cardTranslucency: 1, showsLiquidGlass: glass, onBackdropFrameChange: { _, _ in },
            adornment: {
                Color.clear.frame(height: 38).overlay(alignment: .trailing) {
                    TintProbe().frame(width: 20).offset(x: 20)
                }
            }
        ) {
            Color.clear
        }
        let content = surface.frame(width: 100, height: 82).frame(width: 140, height: 82, alignment: .leading)
            .background(.white)
        let image = NSBitmapImageRep(cgImage: try #require(ImageRenderer(content: content).cgImage))
        func brightness(x: Int, y: Int) throws -> CGFloat {
            try #require(image.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB)).brightnessComponent
        }

        for y in [2, 20, 37] {
            #expect(abs(try brightness(x: 110, y: y) - brightness(x: 90, y: y)) < 0.02)
        }
        #expect(try brightness(x: 90, y: 37) > (glass ? 0.05 : -1))
    }
}

/// Fills its frame with the tint the island surface hands its adornment.
private struct TintProbe: View {
    @Environment(\.islandAdornmentTint) private var tint

    var body: some View {
        Rectangle().fill(tint.gradient)
    }
}

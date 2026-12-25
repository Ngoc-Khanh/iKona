import AppKit
import SwiftUI
import Testing
@testable import IKonaPresentation

@MainActor
@Suite("IslandSurface")
struct IslandSurfaceTests {
    @Test("the sampled floating hit contour matches the rendered outline at the outer bottom corner")
    func floatingCompactOutlineSample() throws {
        let outline = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let bounds = CGRect(x: 0, y: 0, width: 279, height: 32)
        let transform = CGAffineTransform(a: 1.09, b: 0, c: 0, d: 1.15, tx: -155, ty: 0)
        let region = IslandSurface<RoundedRectangle, EmptyView, Color>.compactHitRegion(
            outline: outline, bounds: bounds, transform: transform, rowWidth: 279, rowHeight: 32
        )
        let corner = CGPoint(x: -154, y: 35)
        let opaque = CGPoint(x: -135, y: 35)
        #expect(region.row.contains(corner))
        #expect(!region.outline.contains(corner))
        #expect(region.outline.contains(opaque))
        let renderer = ImageRenderer(content: outline.fill(.black).frame(width: 279, height: 32))
        let image = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        #expect(image.colorAt(x: 1, y: 30)?.alphaComponent == 0)
        #expect(image.colorAt(x: 18, y: 30)?.alphaComponent == 1)
    }

    @Test("a compact adornment can draw beyond the outline with a clear gap")
    func detachedAdornment() throws {
        let surface = IslandSurface(
            outline: RoundedRectangle(cornerRadius: 10), width: 100, height: 38, compactWidth: 100, compactHeight: 38,
            horizontalScale: 1, verticalScale: 1, centerOffset: 0, expansion: 0,
            cardTranslucency: 0, showsLiquidGlass: false, onBackdropFrameChange: { _ in },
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

    @Test("Monitor clearance masks after animation and keeps the reserved band fixed to the notch",
          arguments: [(1.0, 0.0), (1.09, -2.5), (1.09, 6.0)])
    func monitorNotchMask(scale: Double, offset: Double) throws {
        let surface = IslandSurface(
            outline: Rectangle(), width: 375, height: 66, compactWidth: 296, compactHeight: 38,
            horizontalScale: scale, verticalScale: 1.15, centerOffset: offset, expansion: 0,
            cardTranslucency: 0, showsLiquidGlass: false, onBackdropFrameChange: { _ in },
            adornment: { EmptyView() }
        ) {
            Color.white.modifier(IslandMonitorCompactClearance(notchWidth: 220, notchHeight: 38))
        }
        let image = NSBitmapImageRep(cgImage: try #require(
            ImageRenderer(content: surface.frame(width: 460, height: 85, alignment: .top)).cgImage
        ))
        for x in [117, 230, 343] {
            #expect(image.colorAt(x: x, y: 15)?.brightnessComponent == 0)
        }
        for x in [112, 348] {
            #expect(image.colorAt(x: x, y: 15)?.brightnessComponent == 1)
        }
        #expect(image.colorAt(x: 230, y: 55)?.brightnessComponent == 1)
    }

    @Test("an incoming compact probe cannot leak while the host is still on an unguarded animation sample")
    func monitorNotchFirstVisibleSample() throws {
        // Approximate the saved first-light boundary: the blur tail is inside the band, but the
        // bright core is outside it. Hold geometry constant to isolate missing guard vs. the transform.
        let surface = IslandSurface(
            outline: Rectangle(), width: 375, height: 38, compactWidth: 296, compactHeight: 38,
            horizontalScale: 1, verticalScale: 1, centerOffset: -2.5, expansion: 0,
            cardTranslucency: 0, showsLiquidGlass: false, onBackdropFrameChange: { _ in },
            adornment: { EmptyView() }
        ) {
            ZStack {
                Rectangle().fill(.white).frame(width: 12, height: 14).offset(x: 122).blur(radius: 2)
            }
            .frame(width: 375, height: 38)
            .modifier(IslandMonitorCompactClearance(notchWidth: 220, notchHeight: 38))
        }
        let renderer = ImageRenderer(content: surface.frame(width: 460, height: 38))
        renderer.scale = 2
        let image = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        #expect((image.colorAt(x: 687, y: 38)?.brightnessComponent ?? 0) == 0)
        #expect((image.colorAt(x: 700, y: 38)?.brightnessComponent ?? 0) > 0.8)
    }

    @Test("the adornment's tint matches the body beside it", arguments: [false, true])
    func adornmentTint(glass: Bool) throws {
        // A 38 pt compact row over a 44 pt peek row; the probe hangs off the right edge.
        let surface = IslandSurface(
            outline: Rectangle(), width: 100, height: 82, compactWidth: 100, compactHeight: 38,
            horizontalScale: 1, verticalScale: 1, centerOffset: 0, expansion: 0,
            cardTranslucency: 1, showsLiquidGlass: glass, onBackdropFrameChange: { _ in },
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

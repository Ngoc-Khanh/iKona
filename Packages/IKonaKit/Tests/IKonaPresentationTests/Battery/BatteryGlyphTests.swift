@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("BatteryGlyph")
struct BatteryGlyphTests {
    @Test("Charging shows a dim green track even when the fill is empty")
    func emptyChargingTrack() throws {
        let glyph = BatteryGlyph(level: 0, tint: .green, isCharging: true, fillsOnAppear: true)
        let image = try #require(ImageRenderer(content: glyph).cgImage)
        let track = try pixel(in: image, x: 10, y: image.height / 2)
        #expect(track.green > track.red + 15)
    }

    @Test("A non-charging notice keeps its gray outline and clear interior")
    func warningOutline() throws {
        let image = try #require(ImageRenderer(content: BatteryGlyph(level: 0.2, tint: .red)).cgImage)
        let edge = try pixel(in: image, x: 10, y: 0)
        let interior = try pixel(in: image, x: 15, y: image.height / 2)
        #expect(edge.red > 0 && edge.red == edge.green)
        #expect(interior.red == 0 && interior.green == 0)
    }

    private func pixel(in image: CGImage, x: Int, y: Int) throws -> (red: Int, green: Int) {
        let bitmap = try #require(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ))
        bitmap.draw(image, in: CGRect(x: -x, y: -y, width: image.width, height: image.height))
        let rgba = try #require(bitmap.data).assumingMemoryBound(to: UInt8.self)
        return (Int(rgba[0]), Int(rgba[1]))
    }
}

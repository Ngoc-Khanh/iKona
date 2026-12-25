import IKonaDomain
@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("ClaudeUsagePlayingMascot")
struct ClaudeUsagePlayingMascotTests {
    @Test("without downloaded artwork the mascot renders its orange bundled image")
    func unloaded() throws {
        let mascot = ClaudeUsagePlayingMascot(pose: .working, set: nil, height: 16)
        let image = try #require(ImageRenderer(content: mascot).cgImage)
        #expect(image.height == 16)
        // Average the rendered figure into a single RGBA pixel. A blank or mint fallback fails.
        let bitmap = try #require(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ))
        bitmap.interpolationQuality = .high
        bitmap.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let rgba = try #require(bitmap.data).assumingMemoryBound(to: UInt8.self)
        #expect(rgba[0] > rgba[1] && rgba[1] > rgba[2])
    }
}

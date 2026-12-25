#if DEBUG
import SwiftUI
import Testing
@testable import IKonaPresentation

@MainActor
@Suite("MusicMediaKeyPreview")
struct MusicMediaKeyPreviewTests {
    @Test("the body reaches the top of the sample screen and rounds away at the bottom corner")
    func attachedOutline() throws {
        let image = try #require(ImageRenderer(content: MusicMediaKeyPreview()).cgImage)
        let x = image.width / 2 - 146
        #expect(try brightness(in: image, x: x, y: 17) < 20)
        #expect(try brightness(in: image, x: x, y: 52) > 40)
    }

    private func brightness(in image: CGImage, x: Int, y: Int) throws -> UInt8 {
        let pixel = try #require(image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)))
        let buffer = try #require(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
        ))
        buffer.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return try #require(buffer.data).load(as: UInt8.self)
    }
}
#endif

import CoreGraphics
import Foundation
import ImageIO
@testable import IKonaPresentation
import Testing
import UniformTypeIdentifiers

@MainActor
@Suite("MusicArtworkDecoder")
struct MusicArtworkDecoderTests {
    private static func png(width: Int, height: Int) throws -> Data {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(srgbRed: 0.2, green: 0.4, blue: 0.8, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    @Test("aspect ratio keeps the artwork's shape between square and 16:9", arguments: [
        (100, 100, 1.0),
        (160, 90, 16.0 / 9),
        (120, 90, 4.0 / 3),
        (300, 100, 16.0 / 9),
        (90, 160, 1.0),
    ])
    func aspectRatio(width: Int, height: Int, expected: Double) throws {
        let image = try #require(MusicArtworkDecoder.image(from: Self.png(width: width, height: height)))
        #expect(abs(MusicArtworkDecoder.aspectRatio(of: image) - expected) < 0.02)
    }

    @Test("no artwork is square")
    func missing() {
        #expect(MusicArtworkDecoder.aspectRatio(of: nil) == 1)
    }
}

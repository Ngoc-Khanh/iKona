import IKonaDomain
import CoreGraphics
import Foundation
@testable import IKonaPresentation
import Testing

@Suite("ClaudeUsageMascotImage")
struct ClaudeUsageMascotImageTests {
    @Test("the transparent margin is cut off and the place on the canvas is kept")
    func trims() throws {
        let data = try testImageData(width: 100, height: 80, opaque: [CGRect(x: 40, y: 30, width: 20, height: 10)])
        let frames = try #require(ClaudeUsageMascotImage.frames(from: data))
        #expect(frames.images.map(\.width) == [20])
        #expect(frames.images.map(\.height) == [10])
        // Fractions of the canvas width, from the top left.
        #expect(frames.box == CGRect(x: 0.4, y: 0.4, width: 0.2, height: 0.1))
    }

    @Test("an animation keeps its frames and timing, cut to what any frame paints")
    func animation() throws {
        let data = try testImageData(width: 100, height: 100, opaque: [
            CGRect(x: 20, y: 20, width: 20, height: 20),
            CGRect(x: 50, y: 20, width: 20, height: 40),
        ])
        let frames = try #require(ClaudeUsageMascotImage.frames(from: data))
        #expect(frames.images.map(\.width) == [50, 50])
        #expect(frames.images.map(\.height) == [40, 40])
        #expect(frames.delays == [.milliseconds(250), .milliseconds(250)])
    }

    @Test("a large picture is decoded only as sharp as the island needs")
    func decodesSmall() throws {
        let data = try testImageData(width: 1_000, height: 500, opaque: [CGRect(x: 400, y: 200, width: 200, height: 100)])
        let frames = try #require(ClaudeUsageMascotImage.frames(from: data))
        // 256 pixels across the canvas: the figure, a fifth of it, is about 51 pixels wide; scaling
        // softens each edge by a pixel.
        let width = try #require(frames.images.first?.width)
        #expect((51...53).contains(width))
        // Still fractions of the canvas width, give or take those edge pixels.
        let expected = CGRect(x: 0.4, y: 0.2, width: 0.2, height: 0.1)
        for (value, target) in zip(
            [frames.box.minX, frames.box.minY, frames.box.width, frames.box.height],
            [expected.minX, expected.minY, expected.width, expected.height]
        ) {
            #expect(abs(value - target) <= 2.0 / 256)
        }
    }

    @Test("a frame holds only its own pixels, not the whole decoded canvas")
    func ownsPixels() throws {
        let data = try testImageData(width: 256, height: 256, opaque: [CGRect(x: 100, y: 100, width: 16, height: 8)])
        let image = try #require(ClaudeUsageMascotImage.frames(from: data)?.images.first)
        // A cropped image keeps the canvas's rows; a copy has rows only as wide as itself.
        #expect(image.bytesPerRow < 256 * 4)
    }

    @Test("what shows nothing is rejected")
    func rejects() throws {
        #expect(ClaudeUsageMascotImage.frames(from: Data("no".utf8)) == nil)
        let empty = try testImageData(width: 10, height: 10, opaque: [.zero])
        #expect(ClaudeUsageMascotImage.frames(from: empty) == nil)
    }
}

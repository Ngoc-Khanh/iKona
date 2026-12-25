import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

/// The bytes of a solid PNG of the given size.
func testImageData(width: Int, height: Int) throws -> Data {
    try testImageData(width: width, height: height, opaque: [CGRect(x: 0, y: 0, width: width, height: height)])
}

/// The bytes of a transparent picture with one frame per rectangle, each painted red: a PNG for one
/// frame, a GIF for more.
func testImageData(width: Int, height: Int, opaque: [CGRect], delay: Double = 0.25) throws -> Data {
    let data = NSMutableData()
    let type = opaque.count > 1 ? UTType.gif : UTType.png
    let destination = try #require(
        CGImageDestinationCreateWithData(data, type.identifier as CFString, opaque.count, nil)
    )
    for rectangle in opaque {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(rectangle)
        let image = try #require(context.makeImage())
        let properties = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
    }
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

import CoreGraphics
import Foundation
import ImageIO

/// Decodes artwork bytes into a thumbnail small enough for the island. Callable off the main actor.
nonisolated enum MusicArtworkDecoder {
    private static let maximumPixelSize = 256

    static func image(from data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Width over height, kept between square and 16:9 so a video thumbnail shows whole and a portrait
    /// image does not grow tall. Square without an image.
    static func aspectRatio(of image: CGImage?) -> CGFloat {
        guard let image, image.height > 0 else { return 1 }
        return min(max(CGFloat(image.width) / CGFloat(image.height), 1), 16.0 / 9)
    }

    /// The image's average colour, lifted towards white when it is too dark to read on black.
    static func tint(of image: CGImage) -> CGColor? {
        var pixel = [UInt8](repeating: 0, count: 4)
        let drawn = pixel.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        guard drawn else { return nil }
        var components = pixel.prefix(3).map { CGFloat($0) / 255 }
        let luminance = 0.2126 * components[0] + 0.7152 * components[1] + 0.0722 * components[2]
        let minimumLuminance: CGFloat = 0.45
        if luminance < minimumLuminance {
            let lift = (minimumLuminance - luminance) / (1 - luminance)
            components = components.map { $0 + (1 - $0) * lift }
        }
        return CGColor(srgbRed: components[0], green: components[1], blue: components[2], alpha: 1)
    }
}

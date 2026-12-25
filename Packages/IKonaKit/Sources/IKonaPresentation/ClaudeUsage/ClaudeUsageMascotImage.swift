import IKonaDomain
import IKonaApplication
import CoreGraphics
import Foundation
import ImageIO

/// The frames of one mascot picture: one for a still, more for an animation.
nonisolated struct ClaudeUsageMascotFrames: Sendable {
    let images: [CGImage]
    let delays: [Duration]
    /// Where the frames sit on the picture's canvas, in fractions of its width from the top left, so
    /// pictures drawn on the same canvas line up and keep their sizes.
    let box: CGRect
}

/// The mascot's still picture and optional animations.
nonisolated struct ClaudeUsageMascotSet: Sendable {
    let still: ClaudeUsageMascotFrames
    let dancing: ClaudeUsageMascotFrames?
    let typing: ClaudeUsageMascotFrames?
    let waving: ClaudeUsageMascotFrames?
}

nonisolated enum ClaudeUsageMascotImage {
    /// Large enough that the figure, cut from its wide canvas, still has about twice the pixels the
    /// island draws it with (about 20 points tall at most, on a Retina screen). Every decoded frame is
    /// kept in memory, so a larger canvas costs megabytes for detail nobody sees.
    private static let decodingPixelSize = 256
    private static let maximumFrameCount = 60
    private static let defaultDelay = 0.1

    /// The frames without the margin that is transparent in all of them, or `nil` when `data` shows
    /// nothing.
    static func frames(from data: Data) -> ClaudeUsageMascotFrames? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let indices = 0..<min(CGImageSourceGetCount(source), maximumFrameCount)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: decodingPixelSize,
        ]
        let decoded = indices.compactMap { CGImageSourceCreateThumbnailAtIndex(source, $0, options as CFDictionary) }
        guard let canvas = decoded.first, decoded.count == indices.count else { return nil }
        // One box for all frames, so the figure does not jump around while it moves.
        let box = decoded.reduce(CGRect.null) { $0.union(paintedBounds(of: $1)) }
        guard !box.isNull else { return nil }
        let images = decoded.compactMap { copy(of: $0, in: box) }
        guard images.count == decoded.count else { return nil }
        let width = CGFloat(canvas.width)
        return ClaudeUsageMascotFrames(
            images: images,
            delays: indices.map { delay(of: source, at: $0) },
            box: CGRect(x: box.minX / width, y: box.minY / width, width: box.width / width, height: box.height / width)
        )
    }

    private static func delay(of source: CGImageSource, at index: Int) -> Duration {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
        let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        let png = properties?[kCGImagePropertyPNGDictionary] as? [CFString: Any]
        let seconds = gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double
            ?? png?[kCGImagePropertyAPNGUnclampedDelayTime] as? Double
            ?? defaultDelay
        return .milliseconds(Int((max(seconds, 0.02) * 1_000).rounded()))
    }

    /// The part of `image` inside `rect`, in a bitmap of its own: `CGImage.cropping(to:)` would keep the
    /// whole decoded canvas alive for every frame.
    private static func copy(of image: CGImage, in rect: CGRect) -> CGImage? {
        guard let cropped = image.cropping(to: rect), let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: cropped.width, height: cropped.height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }
        context.draw(cropped, in: CGRect(x: 0, y: 0, width: cropped.width, height: cropped.height))
        return context.makeImage()
    }

    /// The smallest rectangle holding every visible pixel, with the origin at the top left.
    private static func paintedBounds(of image: CGImage) -> CGRect {
        let (width, height) = (image.width, image.height)
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let buffer = context.data else { return .null }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let pixels = buffer.assumingMemoryBound(to: UInt8.self)
        var (left, top, right, bottom) = (width, height, -1, -1)
        for y in 0..<height {
            for x in 0..<width where pixels[(y * width + x) * 4 + 3] > 8 {
                (left, top) = (min(left, x), min(top, y))
                (right, bottom) = (max(right, x), max(bottom, y))
            }
        }
        guard right >= 0 else { return .null }
        return CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
    }
}

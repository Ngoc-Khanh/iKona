import CoreGraphics
import IKonaDomain

/// A bounded alpha feather around the expanded body, in local top-left coordinates.
nonisolated struct IslandBackdropMask: Equatable {
    private static let outset = IslandMetrics.backdropOutset
    private static let cornerRadius: CGFloat = 32

    let bodyFrame: CGRect
    let size: CGSize
    private let hasNotch: Bool

    init(bodySize: CGSize, hasNotch: Bool) {
        let top = hasNotch ? 0 : IslandMetrics.floatingTopInset
        let outset = Self.outset
        bodyFrame = CGRect(origin: CGPoint(x: outset, y: top), size: bodySize)
        size = CGSize(width: bodySize.width + 2 * outset, height: bodyFrame.maxY + outset)
        self.hasNotch = hasNotch
    }

    /// Maps the cached image to the current body frame without remaking it on every animation frame.
    /// The input uses top-left coordinates relative to the host's top center; AppKit uses bottom-left.
    func effectFrame(for animatedBody: CGRect, in bounds: CGRect) -> CGRect {
        let widthScale = animatedBody.width / bodyFrame.width
        let heightScale = animatedBody.height / bodyFrame.height
        let height = size.height * heightScale
        return CGRect(
            x: bounds.midX + animatedBody.minX - bodyFrame.minX * widthScale,
            y: bounds.maxY - animatedBody.minY + bodyFrame.minY * heightScale - height,
            width: size.width * widthScale, height: height
        )
    }

    func opacity(at point: CGPoint) -> CGFloat {
        let radius = hasNotch && point.y < bodyFrame.midY ? 0 : Self.cornerRadius
        let horizontal = abs(point.x - bodyFrame.midX) - (bodyFrame.width / 2 - radius)
        let vertical = abs(point.y - bodyFrame.midY) - (bodyFrame.height / 2 - radius)
        let distance = hypot(max(0, horizontal), max(0, vertical)) + min(0, max(horizontal, vertical)) - radius
        // Falls away from the body at once and tails off far out: a flatter curve reads as a thick rim.
        let remaining = min(max(1 - distance / Self.outset, 0), 1)
        let feather = remaining * remaining.squareRoot()
        // Floating layout has only six points above the body: fade within that space, not offscreen.
        return hasNotch ? feather : feather * Self.smoothStep(point.y / bodyFrame.minY)
    }

    /// The feather as one alpha byte per backing pixel, sampled at pixel centres, top row first.
    func alphaBitmap(scale: CGFloat) -> IslandBackdropAlphaBitmap {
        let width = Int((size.width * scale).rounded(.up)), height = Int((size.height * scale).rounded(.up))
        var bytes = [UInt8](repeating: 0, count: width * height)
        bytes.withUnsafeMutableBufferPointer { buffer in
            for row in 0..<height {
                let y = (CGFloat(row) + 0.5) / scale
                for column in 0..<width {
                    let point = CGPoint(x: (CGFloat(column) + 0.5) / scale, y: y)
                    buffer[row * width + column] = UInt8((opacity(at: point) * 255).rounded())
                }
            }
        }
        return IslandBackdropAlphaBitmap(width: width, height: height, bytes: bytes)
    }

    private static func smoothStep(_ value: CGFloat) -> CGFloat {
        let progress = min(max(value, 0), 1)
        return progress * progress * (3 - 2 * progress)
    }
}

/// Alpha-only pixels for the backdrop mask: a quarter of the memory of an RGBA bitmap.
nonisolated struct IslandBackdropAlphaBitmap: Equatable {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    func alpha(column: Int, row: Int) -> UInt8 { bytes[row * width + column] }
}

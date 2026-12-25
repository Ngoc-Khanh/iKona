#if DEBUG
import IKonaDomain
@testable import IKonaPresentation
import SwiftUI

/// Where the two sides of a drawn pill begin and end, in points. A row that misses a side throws.
@MainActor
public struct IslandPillRow {
    public struct NothingDrawn: Error {}

    public let width: CGFloat
    public let left: ClosedRange<CGFloat>
    public let right: ClosedRange<CGFloat>

    public init(provider: any IslandContentProvider, activity: IslandActivity, language: String) throws {
        let screen = IslandLayout(compactSize: .init(width: 200, height: 32),
                                  expandedSize: .init(width: 340, height: 176), notchWidth: 0)
        let extent = provider.compactEntryExtent(for: activity) ?? .zero
        let layout = IslandPill.layout(screen, contentWidth: provider.compactContentWidth(for: activity), roomBelow: 0)
        let scale: CGFloat = 2
        let renderer = ImageRenderer(content: IslandCompactLayer(
            provider: provider, activity: activity, layout: layout, mode: .compact, extent: extent,
            hoverRegion: nil, onExtentChange: { _ in }, open: {}
        )
        .environment(\.islandHasNotch, false)
        .environment(\.locale, Locale(identifier: language)))
        renderer.scale = scale
        guard let image = renderer.cgImage else { throw NothingDrawn() }
        let drawn = try Self.drawnColumns(of: image).map { CGFloat($0) / scale }
        let middle = extent.leading + layout.compactSize.width / 2
        let leading = drawn.filter { $0 < middle }, trailing = drawn.filter { !($0 < middle) }
        guard let first = leading.first, let end = leading.last, let start = trailing.first, let last = trailing.last
        else { throw NothingDrawn() }
        width = CGFloat(image.width) / scale
        left = first...end + 1 / scale
        right = start...last + 1 / scale
    }

    /// The pixel columns where something is visible.
    public static func drawnColumns(of image: CGImage) throws -> [Int] {
        var alpha = [UInt8](repeating: 0, count: image.width * image.height)
        let isDrawn = alpha.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard isDrawn else { throw NothingDrawn() }
        return (0..<image.width).filter { column in
            (0..<image.height).contains { alpha[$0 * image.width + column] > 20 }
        }
    }
}
#endif

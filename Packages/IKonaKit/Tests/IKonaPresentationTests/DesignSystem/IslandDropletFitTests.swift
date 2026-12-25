@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("IslandDropletFit")
struct IslandDropletFitTests {
    @Test("a 38 pt row keeps the designed droplet and a taller one does not enlarge it", arguments: [38.0, 44.0])
    func designedSize(rowHeight: Double) {
        #expect(IslandDropletFit(rowHeight: rowHeight, hasNotch: true) == .designed)
    }

    @Test("a row without a height keeps the designed droplet")
    func emptyRow() {
        #expect(IslandDropletFit(rowHeight: 0, hasNotch: true) == .designed)
    }

    @Test("on a pill nothing is drawn above or below its 32 pt row in any frame", arguments: [true, false])
    func staysInsidePill(showing: Bool) throws {
        let fit = IslandDropletFit(rowHeight: 32, hasNotch: false)
        for frame in frames(showing: showing) {
            let rows = try drawnRows(of: frame, fit: fit)
            #expect(rows.isEmpty || (rows.lowerBound >= -16 && rows.upperBound <= 16), "\(frame): \(rows)")
        }
    }

    @Test("a settled droplet fits a 32 pt notch")
    func fitsShortNotch() throws {
        let rows = try drawnRows(of: .detached, fit: IslandDropletFit(rowHeight: 32, hasNotch: true))
        #expect(rows.lowerBound >= -16 && rows.upperBound <= 16)
        #expect(rows.count >= 29)
    }

    @Test("on a pill the settled droplet leaves nothing behind the body, whose corner may be rounder")
    func noAnchorAtRest() throws {
        let pill = try mask(of: .detached, fit: IslandDropletFit(rowHeight: 32, hasNotch: false))
        #expect(pill.columns(upTo: 0) == 0)
        let notch = try mask(of: .detached, fit: .designed)
        #expect(notch.columns(upTo: 0) > 0)
    }

    private func frames(showing: Bool) -> [IslandDroplet] {
        let initial: IslandDroplet = showing ? .hidden : .detached
        let timeline = KeyframeTimeline(initialValue: initial) {
            IslandDroplet.keyframes(from: initial, showing: showing)
        }
        return (0...27).map { timeline.value(time: timeline.duration * Double($0) / 27) }
    }

    /// Rows with visible pixels, in points from the centre line.
    private func drawnRows(of frame: IslandDroplet, fit: IslandDropletFit) throws -> Range<Int> {
        try mask(of: frame, fit: fit).rows
    }

    private func mask(of frame: IslandDroplet, fit: IslandDropletFit) throws -> Pixels {
        let mask = IslandDropletMask(edge: .trailing, droplet: frame) { EmptyView() }
            .environment(\.islandDropletFit, fit)
        return try Pixels(#require(ImageRenderer(content: mask).cgImage))
    }

    private struct Pixels {
        let width: Int
        let height: Int
        let alpha: [UInt8]

        init(_ image: CGImage) throws {
            width = image.width
            height = image.height
            let buffer = try #require(CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
            ))
            buffer.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            alpha = Array(UnsafeRawBufferPointer(start: buffer.data, count: width * height))
        }

        var rows: Range<Int> {
            let drawn = (0..<height).filter { row in alpha[row * width..<(row + 1) * width].contains { $0 > 128 } }
            guard let first = drawn.first, let last = drawn.last else { return 0..<0 }
            return first - height / 2..<last + 1 - height / 2
        }

        /// How many visible pixels lie left of `x`, in points from the island's edge.
        func columns(upTo x: Int) -> Int {
            alpha.indices.count { alpha[$0] > 128 && $0 % width < width / 2 + x }
        }
    }
}

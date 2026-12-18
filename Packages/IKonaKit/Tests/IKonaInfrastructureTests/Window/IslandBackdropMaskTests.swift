import CoreGraphics
@testable import IKonaInfrastructure
import Testing

@Suite("Island backdrop mask")
struct IslandBackdropMaskTests {
    @Test("blur fades out past the sides and bottom rather than ending at the panel edge")
    func featheredEdges() {
        let mask = IslandBackdropMask(bodySize: CGSize(width: 380, height: 178), hasNotch: true)
        let middle = CGPoint(x: mask.bodyFrame.midX, y: mask.bodyFrame.midY)
        let side = mask.bodyFrame.maxX
        let bottom = mask.bodyFrame.maxY
        #expect(mask.opacity(at: middle) == 1)
        #expect(mask.opacity(at: CGPoint(x: side, y: middle.y)) == 1)
        #expect(mask.opacity(at: CGPoint(x: side + 8, y: middle.y)) >
                mask.opacity(at: CGPoint(x: side + 16, y: middle.y)))
        #expect(mask.opacity(at: CGPoint(x: side + 16, y: middle.y)) > 0)
        #expect(mask.opacity(at: CGPoint(x: mask.size.width, y: middle.y)) == 0)
        #expect(mask.opacity(at: CGPoint(x: middle.x, y: bottom + 8)) > 0)
        #expect(mask.opacity(at: CGPoint(x: middle.x, y: mask.size.height)) == 0)
    }

    @Test("blur follows the rounded corners and does not extend above the display")
    func cornersAndTop() {
        let size = CGSize(width: 340, height: 176)
        let notched = IslandBackdropMask(bodySize: size, hasNotch: true)
        let floating = IslandBackdropMask(bodySize: size, hasNotch: false)
        #expect(notched.bodyFrame.minY == 0)
        #expect(floating.bodyFrame.minY == 6)
        #expect(floating.opacity(at: CGPoint(x: floating.bodyFrame.midX, y: 0)) == 0)
        #expect(notched.opacity(at: CGPoint(x: notched.bodyFrame.maxX, y: notched.bodyFrame.maxY)) < 1)
        #expect(floating.opacity(at: CGPoint(x: floating.bodyFrame.maxX, y: floating.bodyFrame.minY)) < 1)
    }
}

@Suite("Island backdrop mask pixels")
struct IslandBackdropMaskPixelsTests {
    @Test("one alpha byte per backing pixel, top row first, matching the feather at each pixel centre")
    func alphaPixels() {
        let mask = IslandBackdropMask(bodySize: CGSize(width: 100, height: 60), hasNotch: true)
        let bitmap = mask.alphaBitmap(scale: 2)

        #expect(bitmap.width == Int(mask.size.width * 2))
        #expect(bitmap.height == Int(mask.size.height * 2))
        #expect(bitmap.bytes.count == bitmap.width * bitmap.height)
        // The body's top centre is fully covered; the bottom row lies outside the feather.
        #expect(bitmap.alpha(column: bitmap.width / 2, row: 0) == 255)
        #expect(bitmap.alpha(column: bitmap.width / 2, row: bitmap.height - 1) == 0)
        for (column, row) in [(10, 10), (bitmap.width / 2, bitmap.height - 30), (bitmap.width - 5, 40)] {
            let centre = CGPoint(x: (CGFloat(column) + 0.5) / 2, y: (CGFloat(row) + 0.5) / 2)
            #expect(bitmap.alpha(column: column, row: row) == UInt8((mask.opacity(at: centre) * 255).rounded()))
        }
    }

    @Test("a fractional backing size rounds up so the bitmap covers the whole mask")
    func roundsUp() {
        let mask = IslandBackdropMask(bodySize: CGSize(width: 100.5, height: 60), hasNotch: false)
        let bitmap = mask.alphaBitmap(scale: 1)
        #expect(bitmap.width == Int(mask.size.width.rounded(.up)))
    }
}

@Suite("Island backdrop mask cache")
struct IslandBackdropMaskCacheTests {
    private func key(width: CGFloat, scale: CGFloat = 2) -> IslandBackdropMaskCache<String>.Key {
        .init(mask: IslandBackdropMask(bodySize: CGSize(width: width, height: 100), hasNotch: true), scale: scale)
    }

    @Test("returns what was stored for an equal mask and scale only")
    func lookup() {
        var cache = IslandBackdropMaskCache<String>(capacity: 2)
        cache.insert("a", for: key(width: 300))
        #expect(cache.image(for: key(width: 300)) == "a")
        #expect(cache.image(for: key(width: 300, scale: 1)) == nil)
        #expect(cache.image(for: key(width: 310)) == nil)
    }

    @Test("drops the least recently used image when full")
    func evictsLeastRecentlyUsed() {
        var cache = IslandBackdropMaskCache<String>(capacity: 2)
        cache.insert("a", for: key(width: 300))
        cache.insert("b", for: key(width: 310))
        _ = cache.image(for: key(width: 300))
        cache.insert("c", for: key(width: 320))

        #expect(cache.image(for: key(width: 300)) == "a")
        #expect(cache.image(for: key(width: 310)) == nil)
        #expect(cache.image(for: key(width: 320)) == "c")
    }

    @Test("replaces the image stored for the same key")
    func replaces() {
        var cache = IslandBackdropMaskCache<String>(capacity: 2)
        cache.insert("a", for: key(width: 300))
        cache.insert("b", for: key(width: 300))
        cache.insert("c", for: key(width: 310))
        #expect(cache.image(for: key(width: 300)) == "b")
        #expect(cache.image(for: key(width: 310)) == "c")
    }
}

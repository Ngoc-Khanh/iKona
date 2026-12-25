import Foundation
import ImageIO
@testable import IKonaInfrastructure
import Testing

@Suite("ClaudeMascotArtworkSource")
struct ClaudeMascotArtworkSourceTests {
    @Test("all four mascot poses load from the package bundle")
    func bundledArtwork() async throws {
        let artwork = await ClaudeMascotArtworkSource().artwork()

        #expect(try Self.frameCount(in: artwork.still) == 1)
        #expect(try Self.frameCount(in: artwork.waving) == 17)
        #expect(try Self.frameCount(in: artwork.dancing) == 20)
        #expect(try Self.frameCount(in: artwork.typing) == 43)
    }

    private static func frameCount(in data: Data?) throws -> Int {
        let data = try #require(data)
        let image = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return CGImageSourceGetCount(image)
    }
}

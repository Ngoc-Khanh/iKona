import AppKit
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("Island gradient blur")
struct IslandGradientBlurTests {
    /// The shape of a system effect view: a material layer holding the backdrop and its tints.
    private func material() throws -> (root: CALayer, backdrop: CALayer, tint: CALayer) {
        let backdropClass = try #require(NSClassFromString("CABackdropLayer") as? CALayer.Type)
        let root = CALayer(), material = CALayer(), backdrop = backdropClass.init(), tint = CALayer()
        material.addSublayer(backdrop)
        material.addSublayer(tint)
        root.addSublayer(material)
        return (root, backdrop, tint)
    }

    @Test("the backdrop takes the filter at full resolution and loses the material's tints")
    func filtersBackdrop() throws {
        let (root, backdrop, tint) = try material()

        #expect(IslandGradientBlur.apply("filter", under: root))
        #expect(backdrop.filters as? [String] == ["filter"])
        #expect(backdrop.value(forKey: "scale") as? Double == 1)
        #expect(tint.opacity == 0)
    }

    @Test("without a backdrop layer nothing changes, so the material stays as it is")
    func leavesUnknownStructureAlone() {
        let root = CALayer(), tint = CALayer()
        root.addSublayer(tint)

        #expect(!IslandGradientBlur.apply("filter", under: root))
        #expect(tint.opacity == 1)
    }

    @Test("the system still offers the variable blur filter")
    func filterExists() throws {
        let context = try #require(CGContext(
            data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ))
        let feather = try #require(context.makeImage())

        #expect(IslandGradientBlur.makeFilter(feather: feather) != nil)
    }
}

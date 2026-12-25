import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("Island aside droplet hit routing")
struct IslandAsideHitTests {
    private let wide = ScreenDescriptor(
        frame: CGRect(x: 0, y: 0, width: 1200, height: 800), isMain: false, notchSize: CGSize(width: 150, height: 38)
    )

    @Test("the droplet takes clicks inside its circle and is not a hover region")
    func dropletClicks() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide] in [wide] })
        defer { controller.panel.orderOut(nil) }
        await controller.apply(.compact, monitorPresentationRevision: 0)
        var layouts = await controller.layouts().makeAsyncIterator()
        let layout = try #require(await layouts.next())
        let droplet = CGRect(x: 127, y: 0, width: 37, height: 37)
        let centre = CGPoint(x: wide.frame.midX + 145, y: wide.frame.maxY - 19)

        controller.setAsideHitRect(droplet, layoutRevision: layout.revision + 1)
        controller.updatePointerInside(at: centre)
        #expect(controller.panel.ignoresMouseEvents)

        controller.setAsideHitRect(droplet, layoutRevision: layout.revision)
        controller.updatePointerInside(at: centre)
        #expect(!controller.panel.ignoresMouseEvents)
        #expect(controller.pointerStreams.region == nil)

        controller.updatePointerInside(at: CGPoint(x: wide.frame.midX + 128, y: wide.frame.maxY - 2))
        #expect(controller.panel.ignoresMouseEvents)

        controller.setAsideHitRect(nil, layoutRevision: layout.revision)
        controller.updatePointerInside(at: centre)
        #expect(controller.panel.ignoresMouseEvents)
    }
}

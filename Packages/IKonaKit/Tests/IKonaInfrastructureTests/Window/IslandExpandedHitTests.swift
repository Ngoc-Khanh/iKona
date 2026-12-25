import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("Island expanded hit routing")
struct IslandExpandedHitTests {
    @Test func monitorFramesRefreshNativeClicksWithoutPointerMotion() async throws {
        _ = NSApplication.shared
        let screen = ScreenDescriptor(frame: CGRect(x: 0, y: 0, width: 1200, height: 800),
                                      isMain: true, notchSize: CGSize(width: 150, height: 38))
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil,
                                                screens: { [screen] in [screen] },
                                                pointerLocation: { CGPoint(x: 785, y: 610) })
        defer { controller.panel.orderOut(nil) }
        var layouts = await controller.layouts().makeAsyncIterator()
        let layout = try #require(await layouts.next())
        controller.setExpandedSize(.init(width: 480, height: 200))
        await controller.apply(.expanded, monitorPresentationRevision: 1, isExpandedMonitor: true)
        #expect(controller.pointerStreams.region != nil)
        #expect(controller.panel.ignoresMouseEvents)

        let opening = CGRect(x: -180, y: 0, width: 360, height: 110)
        let corner = CGRect(x: -190, y: 0, width: 380, height: 200)
        let open = CGRect(x: -240, y: 0, width: 480, height: 200)
        func render(_ body: CGRect, revision: UInt64 = 1) {
            controller.setBackdropFrame(body, opacity: 1, layoutRevision: layout.revision,
                                        monitorPresentationRevision: revision,
                                        expandedMonitorOutline: CGPath(roundedRect: body, cornerWidth: 32,
                                                                       cornerHeight: 32, transform: nil))
        }
        render(opening)
        #expect(controller.panel.ignoresMouseEvents)
        render(corner)
        #expect(controller.panel.ignoresMouseEvents)
        render(open)
        #expect(!controller.panel.ignoresMouseEvents)
        render(opening, revision: 0)
        #expect(!controller.panel.ignoresMouseEvents)
        render(opening)
        #expect(controller.panel.ignoresMouseEvents)
        #expect(controller.pointerStreams.region != nil)
    }
}

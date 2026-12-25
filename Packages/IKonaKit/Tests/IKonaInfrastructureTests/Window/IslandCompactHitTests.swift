import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("Island compact hit routing")
struct IslandCompactHitTests {
    private let wide = ScreenDescriptor(
        frame: CGRect(x: 0, y: 0, width: 1200, height: 800), isMain: false, notchSize: CGSize(width: 150, height: 38)
    )
    private let narrow = ScreenDescriptor(
        frame: CGRect(x: 1200, y: 100, width: 504, height: 220), isMain: true, notchSize: nil
    )

    @Test("Monitor wings receive native clicks but peeks and the badge reserve do not")
    func monitorWingHitTesting() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide] in [wide] })
        defer { controller.panel.orderOut(nil) }
        let wing = CGPoint(x: wide.frame.midX - 130, y: wide.frame.maxY - 10)
        await controller.apply(.compact, monitorPresentationRevision: 0)
        controller.setCompactAdornmentReserve(halfWidth: 343)
        controller.setCompactExtent(leading: 42, trailing: 37, bottom: 20)
        controller.updatePointerInside(at: wing)
        #expect(controller.pointerStreams.region == .leading)
        #expect(controller.panel.ignoresMouseEvents)
        var layouts = await controller.layouts().makeAsyncIterator()
        let layout = try #require(await layouts.next())
        let pinch = CGRect(x: -119, y: 0, width: 238, height: 38)
        controller.setBackdropFrame(pinch, opacity: 0, layoutRevision: layout.revision, compactHitRegion: (pinch, CGPath(rect: pinch, transform: nil)))
        controller.updatePointerInside(at: wing)
        #expect(controller.panel.ignoresMouseEvents)
        let swollen = CGRect(x: -169, y: 0, width: 332, height: 43.7)
        controller.setBackdropFrame(swollen, opacity: 0, layoutRevision: layout.revision, compactHitRegion: (swollen, CGPath(rect: swollen, transform: nil)))
        controller.updatePointerInside(at: wing)
        #expect(!controller.panel.ignoresMouseEvents)
        controller.updatePointerInside(at: CGPoint(x: wide.frame.midX - 163, y: wing.y))
        #expect(!controller.panel.ignoresMouseEvents)
        controller.updatePointerInside(at: CGPoint(x: wide.frame.midX - 175, y: wing.y))
        #expect(controller.panel.ignoresMouseEvents)
        controller.updatePointerInside(at: CGPoint(x: wing.x, y: wide.frame.maxY - 45))
        #expect(controller.panel.ignoresMouseEvents)
    }

    @Test("a retiring surface cannot arm Monitor wing clicks on a replacement display")
    func monitorWingBeforeRender() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil,
                                                screens: { [wide, narrow] in [wide, narrow] })
        defer { controller.panel.orderOut(nil) }
        controller.attach(contentView: NSView()) { _ in }
        await controller.apply(.compact, monitorPresentationRevision: 0)
        controller.setCompactExtent(leading: 42, trailing: 37, bottom: 0)
        let wing = CGPoint(x: wide.frame.midX - 130, y: wide.frame.maxY - 18)
        controller.updatePointerInside(at: wing)
        #expect(controller.panel.ignoresMouseEvents)

        var layouts = await controller.layouts().makeAsyncIterator()
        let prior = try #require(await layouts.next())
        let drawn = CGRect(x: -155, y: 0, width: 305, height: 38)
        controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: prior.revision, compactHitRegion: (drawn, CGPath(rect: drawn, transform: nil)))
        controller.updatePointerInside(at: wing)
        #expect(!controller.panel.ignoresMouseEvents)
        await controller.select(.mainDisplay)
        let next = try #require(await layouts.next())
        controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: prior.revision, compactHitRegion: (drawn, CGPath(rect: drawn, transform: nil)))
        controller.updatePointerInside(at: wing)
        #expect(controller.panel.ignoresMouseEvents)
        controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: next.revision, compactHitRegion: (drawn, CGPath(rect: drawn, transform: nil)))
        controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: prior.revision)
        controller.updatePointerInside(at: CGPoint(x: narrow.frame.midX - 130, y: narrow.frame.maxY - 18))
        #expect(!controller.panel.ignoresMouseEvents)
    }

    @Test("transparent floating corners outside the base do not intercept clicks")
    func floatingCornerPassesThrough() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [narrow] in [narrow] })
        defer { controller.panel.orderOut(nil) }
        await controller.apply(.compact, monitorPresentationRevision: 0)
        var layouts = await controller.layouts().makeAsyncIterator()
        let layout = try #require(await layouts.next())
        let drawn = CGRect(x: -142, y: 0, width: 279, height: 32)
        let outline = CGPath(roundedRect: drawn, cornerWidth: 16, cornerHeight: 16, transform: nil)
        controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: layout.revision, compactHitRegion: (drawn, outline))
        let anchor = CGPoint(x: controller.panel.frame.midX, y: controller.panel.frame.maxY)
        controller.updatePointerInside(at: CGPoint(x: anchor.x - 141, y: anchor.y - 31))
        #expect(controller.panel.ignoresMouseEvents)
        controller.updatePointerInside(at: CGPoint(x: anchor.x - 123, y: anchor.y - 31))
        #expect(!controller.panel.ignoresMouseEvents)
    }

    @Test("an old compact callback during expansion or after reentry cannot arm wing clicks")
    func retiredCompactCallbacksPassThrough() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide] in [wide] })
        defer { controller.panel.orderOut(nil) }
        var layouts = await controller.layouts().makeAsyncIterator()
        let layout = try #require(await layouts.next())
        let drawn = CGRect(x: -155, y: 0, width: 305, height: 38)
        let point = CGPoint(x: wide.frame.midX - 130, y: wide.frame.maxY - 18)
        let region = (drawn, CGPath(rect: drawn, transform: nil))
        func render(_ revision: UInt64) {
            controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: layout.revision,
                                        monitorPresentationRevision: revision, compactHitRegion: region)
        }
        func isIgnored() -> Bool {
            controller.updatePointerInside(at: point)
            return controller.panel.ignoresMouseEvents
        }
        await controller.apply(.compact, monitorPresentationRevision: 1)
        render(1)
        #expect(!isIgnored())
        await controller.apply(.expanded, monitorPresentationRevision: 2)
        render(1)
        await controller.apply(.compact, monitorPresentationRevision: 3)
        #expect(isIgnored())
        render(1)
        #expect(isIgnored())
        render(3)
        render(1)
        #expect(!isIgnored())

        // The view observer can draw the next presentation before the window observer applies it.
        await controller.apply(.expanded, monitorPresentationRevision: 4)
        render(5)
        render(3)
        await controller.apply(.compact, monitorPresentationRevision: 5)
        #expect(!isIgnored())
    }

    @Test("a newer compact render immediately stops an armed wing intercepting clicks")
    func futureCompactRenderDisarmsWing() async throws {
        _ = NSApplication.shared
        // Keep the pointer clear of the fixture's legacy base, which always accepts clicks.
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide] in [wide] },
                                                pointerLocation: { .zero })
        defer { controller.panel.orderOut(nil) }
        var layouts = await controller.layouts().makeAsyncIterator()
        let layout = try #require(await layouts.next())
        let drawn = CGRect(x: -155, y: 0, width: 305, height: 38)
        let wing = CGPoint(x: wide.frame.midX - 130, y: wide.frame.maxY - 18)
        let region = (drawn, CGPath(rect: drawn, transform: nil))
        func render(_ revision: UInt64) {
            controller.setBackdropFrame(drawn, opacity: 0, layoutRevision: layout.revision,
                                        monitorPresentationRevision: revision, compactHitRegion: region)
        }

        await controller.apply(.compact, monitorPresentationRevision: 1)
        controller.setCompactExtent(leading: 42, trailing: 37, bottom: 0)
        render(1)
        controller.updatePointerInside(at: wing)
        try #require(!controller.panel.ignoresMouseEvents)
        try #require(controller.pointerStreams.region == .leading)

        render(0)
        #expect(!controller.panel.ignoresMouseEvents)
        render(2)
        // Read the native flag directly, without refreshing the stationary pointer.
        #expect(controller.panel.ignoresMouseEvents)
        #expect(controller.pointerStreams.region == .leading)
        render(1)
        #expect(controller.panel.ignoresMouseEvents)

        await controller.apply(.compact, monitorPresentationRevision: 2)
        #expect(controller.compactHitState.region?.row == drawn)
    }

    @Test("a pill reacts only where it is drawn, and a notch ignores the pill's width")
    func pillWidth() async {
        _ = NSApplication.shared
        for (screen, reach) in [(narrow, 39.0), (wide, 113.0)] {
            let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [screen] })
            defer { controller.panel.orderOut(nil) }
            await controller.apply(.compact, monitorPresentationRevision: 0)
            controller.setCompactExtent(leading: 0, trailing: 0, bottom: 0, pillWidth: 78)
            let y = screen.frame.maxY - 20
            controller.updatePointerInside(at: CGPoint(x: screen.frame.midX - reach + 1, y: y))
            #expect(controller.pointerStreams.region == .leading && !controller.panel.ignoresMouseEvents)
            controller.updatePointerInside(at: CGPoint(x: screen.frame.midX + reach + 1, y: y))
            #expect(controller.pointerStreams.region == nil && controller.panel.ignoresMouseEvents)
        }
    }

    @Test("a pill with a line below reacts across the full width again")
    func pillPeek() async {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [narrow] in [narrow] })
        defer { controller.panel.orderOut(nil) }
        await controller.apply(.compact, monitorPresentationRevision: 0)
        controller.setCompactExtent(leading: 11, trailing: 11, bottom: 44, pillWidth: 200)
        controller.updatePointerInside(at: CGPoint(x: narrow.frame.midX - 110, y: narrow.frame.maxY - 20))
        #expect(controller.pointerStreams.region == .leading)
    }
}

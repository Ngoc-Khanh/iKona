import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("IslandWindowController")
struct IslandWindowControllerTests {
    private let wide = ScreenDescriptor(
        frame: CGRect(x: 0, y: 0, width: 1200, height: 800), isMain: false, notchSize: CGSize(width: 150, height: 38)
    )
    private let narrow = ScreenDescriptor(
        frame: CGRect(x: 1200, y: 100, width: 504, height: 220), isMain: true, notchSize: nil
    )

    @Test("the panel fits the preferred body and bounds it again when the screen changes", .timeLimit(.minutes(1)))
    func panelFitsSelectedDisplay() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide, narrow] in [wide, narrow] })
        defer { controller.panel.orderOut(nil) }
        controller.setExpandedSize(IslandSize(width: 480, height: 200))
        #expect(controller.panel.frame == CGRect(x: 287, y: 550, width: 626, height: 250))
        var layouts = await controller.layouts().makeAsyncIterator()
        #expect(await layouts.next()?.expandedSize == IslandSize(width: 340, height: 178))

        await controller.select(.mainDisplay)
        try #require(controller.panel.frame == CGRect(x: 1184, y: 74, width: 536, height: 240))
        #expect(await layouts.next()?.maximumExpandedSize == IslandSize(width: 456, height: 190))

        let settle = try #require(controller.setExpandedSize(nil))
        settle()
        #expect(controller.panel.frame == CGRect(x: 1192, y: 88, width: 520, height: 226))
    }

    @Test("overlapping transitions retain their largest panel reserve without expanding hit testing")
    func reserveIsNotInteractive() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide] in [wide] })
        defer { controller.panel.orderOut(nil) }
        await controller.apply(.expanded, monitorPresentationRevision: 0)
        let finishOpening = try #require(controller.setExpandedSize(IslandSize(width: 480, height: 200)))
        finishOpening()
        controller.updatePointerInside(at: CGPoint(x: 839, y: 670))
        #expect(!controller.panel.ignoresMouseEvents)
        controller.updatePointerInside(at: CGPoint(x: 841, y: 670))
        #expect(controller.panel.ignoresMouseEvents)

        let stale = try #require(controller.setExpandedSize(IslandSize(width: 460, height: 240)))
        let settle = try #require(controller.setExpandedSize(nil))
        stale()
        #expect(controller.panel.frame == CGRect(x: 287, y: 510, width: 626, height: 290))
        controller.updatePointerInside(at: CGPoint(x: 839, y: 670))
        #expect(controller.panel.ignoresMouseEvents)
        controller.updatePointerInside(at: CGPoint(x: 769, y: 670))
        #expect(!controller.panel.ignoresMouseEvents)

        settle()
        #expect(controller.panel.frame == CGRect(x: 287, y: 572, width: 626, height: 228))
        await controller.apply(.compact, monitorPresentationRevision: 0)
        controller.updatePointerInside(at: CGPoint(x: 451, y: 781)) // 36 pt left of the body: a decorative badge.
        #expect(controller.panel.ignoresMouseEvents)
    }

    @Test("moving to a narrower display drops an outgoing size that could not fit there")
    func displayChangeDropsOutgoingReserve() async throws {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide, narrow] in
            [wide, narrow]
        })
        defer { controller.panel.orderOut(nil) }
        await controller.apply(.expanded, monitorPresentationRevision: 0)
        let finishOpening = try #require(controller.setExpandedSize(IslandSize(width: 800, height: 300)))
        finishOpening()
        #expect(controller.panel.frame.size == CGSize(width: 880, height: 350))
        let finishSwap = try #require(controller.setExpandedSize(nil))
        #expect(controller.panel.frame.size == CGSize(width: 880, height: 350))

        await controller.select(.mainDisplay)
        #expect(controller.panel.frame == CGRect(x: 1192, y: 88, width: 520, height: 226))
        finishSwap()
        #expect(controller.panel.frame == CGRect(x: 1192, y: 88, width: 520, height: 226))
    }

    @Test("a floating display swap holds the old panel while a same-target shrink is in flight", .timeLimit(.minutes(1)))
    func sameTargetDisplayChangeWaitsForRender() async throws {
        _ = NSApplication.shared
        let wideFloating = ScreenDescriptor(frame: wide.frame, isMain: true, notchSize: nil)
        var screens = [wideFloating]
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { screens })
        defer { controller.panel.orderOut(nil) }
        controller.attach(contentView: NSView()) { _ in }
        await controller.apply(.expanded, monitorPresentationRevision: 0)
        var layouts = await controller.layouts().makeAsyncIterator()
        let oldLayout = try #require(await layouts.next())
        let finishOpening = try #require(controller.setExpandedSize(IslandSize(width: 800, height: 300)))
        finishOpening()
        let oldFrame = CGRect(x: 160, y: 444, width: 880, height: 350)
        let finishShrink = try #require(controller.setExpandedSize(nil))
        #expect(controller.panel.frame == oldFrame)

        screens = [narrow]
        await controller.select(.mainDisplay)
        #expect(controller.panel.frame == oldFrame)
        finishShrink()
        #expect(controller.panel.frame == oldFrame)
        let newLayout = try #require(await layouts.next())
        #expect(newLayout.expandedSize == oldLayout.expandedSize)
        #expect(newLayout.revision != oldLayout.revision)
        let body = CGRect(x: -170, y: 0, width: 340, height: 176)
        controller.setBackdropFrame(body, opacity: 1, layoutRevision: oldLayout.revision)
        #expect(controller.panel.frame == oldFrame)
        controller.setBackdropFrame(body, opacity: 1, layoutRevision: newLayout.revision)
        let newFrame = CGRect(x: 1192, y: 88, width: 520, height: 226)
        #expect(controller.panel.frame == newFrame)

        let finishGrowth = try #require(controller.setExpandedSize(IslandSize(width: 456, height: 190)))
        finishGrowth()
        let finishNewShrink = try #require(controller.setExpandedSize(nil))
        finishShrink()
        controller.setBackdropFrame(body, opacity: 1, layoutRevision: newLayout.revision)
        #expect(controller.panel.frame == CGRect(x: 1184, y: 74, width: 536, height: 240))
        finishNewShrink()
        #expect(controller.panel.frame == newFrame)
    }

    @Test("a display move during the unlock hold keeps the lock-only content mounted")
    func lockContentSurvivesDisplayChange() async {
        _ = NSApplication.shared
        var hosts: [NSView] = []
        var updatedLayout: IslandLayout?
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil,
            screens: { [wide, narrow] in [wide, narrow] }, addToLockScreen: { _ in true }, removeFromLockScreen: { _ in })
        defer { controller.panel.orderOut(nil) }
        controller.attachLockScreenContent { _ in
            let host = NSView()
            hosts.append(host)
            return (host, { updatedLayout = $0 })
        }
        #expect(await controller.showOnLockScreen())
        let lockPanel = hosts.first?.window
        await controller.select(.mainDisplay)
        #expect(hosts.count == 1)
        #expect(hosts.first?.window === lockPanel)
        #expect(lockPanel?.frame.midX == narrow.frame.midX)
        #expect(updatedLayout?.hasNotch == false)
        await controller.removeFromLockScreen()
    }

    @Test("only the panel with lock-only content is offered to the lock-screen space")
    func lockPanelPrivacy() async {
        _ = NSApplication.shared
        let desktopContent = NSView()
        let lockContent = NSView()
        var attempted: Int?
        var removed: Int?
        var allowsMove = false
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [wide] in [wide] },
            addToLockScreen: { attempted = $0; return allowsMove }, removeFromLockScreen: { removed = $0 })
        defer { controller.panel.orderOut(nil) }
        controller.attach(contentView: desktopContent, onBackdropAvailabilityChange: { _ in })
        #expect(!(await controller.showOnLockScreen()))
        #expect(attempted == nil)
        controller.attachLockScreenContent { _ in (lockContent, { _ in }) }
        #expect(!(await controller.showOnLockScreen()))
        #expect(attempted != nil && attempted != controller.panel.windowNumber)
        #expect(lockContent.window == nil)
        allowsMove = true
        #expect(await controller.showOnLockScreen())
        #expect(lockContent.window?.windowNumber == attempted)
        #expect(desktopContent.window === controller.panel)
        await controller.removeFromLockScreen()
        #expect(removed == attempted)
        #expect(lockContent.window == nil)
    }

    @Test("a real outside sample confirms a geometry exit without changing its hit region", .timeLimit(.minutes(1)))
    func pointerUpdateOrigins() async {
        var streams: IslandPointerStreams? = IslandPointerStreams()
        guard let updates = streams?.updates() else { return }
        streams?.update(region: .center, isFromMovement: false)
        streams?.update(region: nil, isFromMovement: false)
        streams?.update(region: nil, isFromMovement: true)
        streams?.update(region: nil, isFromMovement: true)
        streams?.update(region: .center, isFromMovement: true)
        streams = nil

        var observed: [IslandPointerUpdate] = []
        for await update in updates { observed.append(update) }
        #expect(observed == [
            IslandPointerUpdate(region: nil, isFromMovement: false),
            IslandPointerUpdate(region: .center, isFromMovement: false),
            IslandPointerUpdate(region: nil, isFromMovement: false),
            IslandPointerUpdate(region: nil, isFromMovement: true),
            IslandPointerUpdate(region: .center, isFromMovement: true),
        ])
    }

    @Test("compact and expanded islands take clicks only inside the island rect", arguments: [
        (IslandMode.hidden, false, true), (.hidden, true, true),
        (.compact, false, true), (.compact, true, false),
        (.expanded, false, true), (.expanded, true, false),
    ])
    func clickRouting(mode: IslandMode, inside: Bool, ignoresClicks: Bool) {
        #expect(IslandWindowController.ignoresMouseEvents(mode: mode, isPointerInside: inside) == ignoresClicks)
    }

    @Test("compact side extents clamp to 0–120 points without changing the bottom", arguments: [
        (-1.0, 160.0, 44.0, 0.0, IslandLayout.maximumCompactExtent),
        (160.0, -1.0, 0.0, IslandLayout.maximumCompactExtent, 0.0),
        (102.0, 54.5, 12.0, 102.0, 54.5),
    ])
    func compactExtentClamp(
        leading: Double, trailing: Double, bottom: Double, expectedLeading: Double, expectedTrailing: Double
    ) {
        let extent = IslandGeometry.clampedCompactExtent(
            leading: CGFloat(leading), trailing: CGFloat(trailing), bottom: CGFloat(bottom)
        )
        #expect(extent.leading == CGFloat(expectedLeading))
        #expect(extent.trailing == CGFloat(expectedTrailing))
        #expect(extent.bottom == CGFloat(bottom))
    }

    @Test("a hidden island stays on screen only behind a notch", arguments: [
        (IslandMode.hidden, true, true), (.hidden, false, false),
        (.compact, false, true), (.expanded, false, true),
    ])
    func staysOnScreen(mode: IslandMode, hasNotch: Bool, expected: Bool) {
        #expect(IslandWindowController.staysOnScreen(mode: mode, hasNotch: hasNotch) == expected)
    }

    // A compact island takes its own clicks in SwiftUI, so a button inside it does not also expand it.
    @Test("the pointer source reports clicks only on a hidden island behind a notch", arguments: [
        (IslandMode.hidden, true, true), (.hidden, false, false),
        (.compact, true, false), (.compact, false, false),
        (.expanded, true, false), (.expanded, false, false),
    ])
    func clickExpands(mode: IslandMode, hasNotch: Bool, expected: Bool) {
        #expect(IslandWindowController.clickExpands(mode: mode, hasNotch: hasNotch) == expected)
    }
}

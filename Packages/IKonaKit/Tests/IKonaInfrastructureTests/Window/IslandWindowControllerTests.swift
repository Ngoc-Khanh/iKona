import CoreGraphics
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("IslandWindowController")
struct IslandWindowControllerTests {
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
        (.compact, true, false), (.compact, false, false), (.expanded, true, false),
    ])
    func clickExpands(mode: IslandMode, hasNotch: Bool, expected: Bool) {
        #expect(IslandWindowController.clickExpands(mode: mode, hasNotch: hasNotch) == expected)
    }
}

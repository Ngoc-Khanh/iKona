import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("Island panel")
struct IslandPanelTests {
    @Test("ordering the panel out to release the keyboard never plays the system fade over the island")
    func noSystemWindowAnimation() {
        #expect(IslandPanel().animationBehavior == .none)
    }

    @Test("Mission Control takes the island away: it freezes a stationary window's picture while it animates")
    func hiddenByMissionControl() {
        let behavior = IslandPanel().collectionBehavior

        #expect(behavior.contains(.transient))
        #expect(!behavior.contains(.stationary))
        #expect(behavior.contains(.canJoinAllSpaces))
    }

    @Test("the lock screen window stays stationary")
    func lockScreenStaysStationary() {
        var behavior: NSWindow.CollectionBehavior = []
        let lockScreen = IslandLockScreenWindow(
            add: { number in
                behavior = NSApplication.shared.window(withWindowNumber: number)?.collectionBehavior ?? []
                return false  // Never ordered in: only the window's setup is checked.
            },
            remove: { _ in }
        )
        lockScreen.attachContent { _ in (NSView(), { _ in }) }
        let layout = IslandLayout(
            compactSize: IslandSize(width: 200, height: 40),
            expandedSize: IslandSize(width: 400, height: 200), notchWidth: 180
        )

        _ = lockScreen.show(layout: layout, frame: CGRect(x: 0, y: 0, width: 200, height: 40))

        #expect(behavior.contains(.stationary))
    }
}

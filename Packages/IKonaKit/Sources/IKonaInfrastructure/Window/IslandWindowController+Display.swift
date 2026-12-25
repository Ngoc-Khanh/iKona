import AppKit
import IKonaDomain

extension IslandWindowController {
    /// The island of one more display, which it never leaves. It does not show on the lock screen.
    public convenience init(geometry: IslandGeometry, glassRenderer: (any IslandGlassRenderer)?,
                            displayID: ConnectedDisplay.ID) {
        self.init(geometry: geometry, glassRenderer: glassRenderer, screens: {
            NSScreen.screens.enumerated().map { ScreenDescriptor(screen: $1, isMain: $0 == 0) }
                .filter { $0.displayID == displayID }
        })
    }

    /// Takes the panel away for good, once a hidden island has played its animation.
    public func close() async {
        try? await Task.sleep(for: IslandMetrics.hideDelay)
        panel.isRetired = true
        panel.updateMonitorKeyboardEligibility(permitted: false)
        updateVisibility()
        panel.contentView = nil
    }

    /// The display the island is on, read from the panel's frame so it is known while the panel is hidden.
    public var displayID: CGDirectDisplayID? {
        let top = CGPoint(x: panel.frame.midX, y: panel.frame.maxY - 1)
        return NSScreen.screens.first { $0.frame.contains(top) }?.displayID
    }

    public func displayID(for display: IslandDisplay) async -> ConnectedDisplay.ID? {
        geometry.selectScreen(screens(), display: display)?.displayID
    }

    public func setFloatingDepartureHeld(_ held: Bool) {
        guard panel.holdsFloatingDeparture != held else { return }
        panel.holdsFloatingDeparture = held
        updateVisibility()
    }
}

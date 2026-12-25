import AppKit

/// A borderless, nonactivating panel. Only the explicitly pinned Monitor may take keyboard focus.
final class IslandPanel: NSPanel {
    /// Mission Control freezes a window's picture while it animates, so a stationary island would only
    /// look late: the island is `.transient` and macOS takes it away at once. The lock screen, which has
    /// no Mission Control, keeps its window stationary.
    init(isStationary: Bool = false) {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .statusBar
        collectionBehavior = [
            .canJoinAllSpaces, isStationary ? .stationary : .transient, .fullScreenAuxiliary, .ignoresCycle
        ]
        hidesOnDeactivate = false
        // The island animates itself. The default fade would blank it while it hands back the keyboard.
        animationBehavior = .none
        isMovable = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        acceptsMouseMovedEvents = true
    }

    var holdsFloatingDeparture = false
    /// Set once the island is taken away for good, so nothing brings the panel back.
    var isRetired = false
    var requestsMonitorKeyboardFocus = false
    private var allowsMonitorKeyboardFocus = false

    func updateMonitorKeyboardEligibility(permitted: Bool) {
        let eligible = requestsMonitorKeyboardFocus && permitted
        guard allowsMonitorKeyboardFocus != eligible else { return }
        allowsMonitorKeyboardFocus = eligible
        if eligible {
            makeKey()
        } else if isKeyWindow {
            // Ordering out releases keyboard ownership through AppKit; toggling canBecomeKey alone
            // does not. Preserve the current visibility until the Island host applies its next mode.
            orderOut(nil)
            orderFrontRegardless()
        }
    }

    override var canBecomeKey: Bool { allowsMonitorKeyboardFocus }
    override var canBecomeMain: Bool { false }
}

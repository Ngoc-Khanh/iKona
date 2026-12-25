import AppKit
import IKonaDomain

extension IslandWindowController {
    /// Only the dedicated lock indicator belongs in this view; the desktop host is never moved.
    public func attachLockScreenContent(
        _ makeContent: @escaping (IslandLayout) -> (view: NSView, updateLayout: (IslandLayout) -> Void)
    ) {
        lockScreenWindow.attachContent(makeContent)
    }

    public func showOnLockScreen() async -> Bool {
        guard let layout, let frame = lockScreenFrame,
              lockScreenWindow.show(layout: layout, frame: frame) else { return false }
        panel.updateMonitorKeyboardEligibility(permitted: false)
        updateVisibility()
        updatePointerInside()
        return true
    }

    public func removeFromLockScreen() async {
        guard isOnLockScreen else { return }
        lockScreenWindow.hide()
        panel.updateMonitorKeyboardEligibility(permitted: mode == .expanded)
        updateVisibility()
        updatePointerInside()
    }
}

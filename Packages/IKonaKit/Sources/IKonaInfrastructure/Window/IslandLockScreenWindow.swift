import AppKit
import IKonaDomain

/// Owns the island's window in the lock-screen space. It never receives desktop content.
final class IslandLockScreenWindow {
    private let add: (Int) -> Bool
    private let remove: (Int) -> Void
    private var panel: IslandPanel?
    private var makeContent: ((IslandLayout) -> (view: NSView, updateLayout: (IslandLayout) -> Void))?
    private var updateContentLayout: ((IslandLayout) -> Void)?
    private var drawnLayout: IslandLayout?

    init(add: @escaping (Int) -> Bool, remove: @escaping (Int) -> Void) {
        self.add = add
        self.remove = remove
    }

    convenience init(space: CGSLockScreenSpace) {
        self.init(add: space.add(windowNumber:), remove: space.remove(windowNumber:))
    }

    var isShown: Bool { panel != nil }

    func attachContent(_ makeContent: @escaping (IslandLayout) -> (NSView, (IslandLayout) -> Void)) {
        self.makeContent = makeContent
    }

    func show(layout: IslandLayout?, frame: CGRect) -> Bool {
        if isShown { return true }
        guard let layout, !frame.isEmpty, let makeContent else { return false }
        let panel = IslandPanel(isStationary: true)
        panel.setFrame(frame, display: false)
        let content = makeContent(layout)
        panel.contentView = content.view
        guard add(panel.windowNumber) else {
            panel.contentView = nil
            return false
        }
        self.panel = panel
        updateContentLayout = content.updateLayout
        drawnLayout = layout
        panel.orderFrontRegardless()
        return true
    }

    func update(layout: IslandLayout, frame: CGRect) {
        guard let panel else { return }
        if drawnLayout != layout {
            updateContentLayout?(layout)
            drawnLayout = layout
        }
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }

    func hide() {
        guard let panel else { return }
        panel.orderOut(nil)
        remove(panel.windowNumber)
        panel.contentView = nil
        self.panel = nil
        updateContentLayout = nil
        drawnLayout = nil
    }
}

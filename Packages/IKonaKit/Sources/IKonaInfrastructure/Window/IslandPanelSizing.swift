import CoreGraphics
import IKonaDomain

/// Separates the screen's base layout, the interactive body, and the room still needed to animate.
struct IslandPanelSizing {
    private(set) var layout: IslandLayout?
    var adornmentReserveHalfWidth: CGFloat = 0
    private var screen: ScreenDescriptor?
    private var expandedSize: IslandSize?
    private var outgoingSize: IslandSize?
    private var transition = 0
    private var heldLayout: IslandLayout?

    var contentLayout: IslandLayout? { heldLayout ?? targetContentLayout }
    var awaitsSurface: Bool { heldLayout != nil }

    private var targetContentLayout: IslandLayout? {
        guard let layout, let expandedSize else { return layout }
        return layout.withExpandedSize(fitting: expandedSize)
    }

    mutating func select(_ screen: ScreenDescriptor, layout: IslandLayout, waitsForSurface: Bool) {
        if self.layout != layout {
            if waitsForSurface { heldLayout = contentLayout }
            outgoingSize = nil
            transition += 1
        }
        self.screen = screen
        self.layout = layout
    }

    mutating func surfaceDidRender(revision: UInt64) -> Bool {
        guard awaitsSurface, layout?.revision == revision else { return false }
        heldLayout = nil
        return true
    }

    mutating func setExpandedSize(_ size: IslandSize?) -> Int? {
        guard expandedSize != size else { return nil }
        if awaitsSurface {
            // The replacement draws its resolved size immediately, with no outgoing body on the new screen.
            expandedSize = size
            return nil
        }
        if let previous = targetContentLayout?.expandedSize {
            outgoingSize = outgoingSize.map { enclosing($0, previous) } ?? previous
        }
        expandedSize = size
        transition += 1
        return transition
    }

    mutating func finishTransition(_ ticket: Int) -> Bool {
        guard transition == ticket, outgoingSize != nil else { return false }
        outgoingSize = nil
        return true
    }

    func lockScreenFrame(using geometry: IslandGeometry) -> CGRect? {
        guard let screen, let layout else { return nil }
        let body = geometry.islandRect(for: .compact, layout: layout, panelFrame: geometry.panelFrame(for: screen, layout: layout))
        // The notched outline draws its top ears outside the compact body's frame.
        return body.insetBy(dx: layout.hasNotch ? -IslandMetrics.overshootMargin : 0, dy: 0)
    }

    func panelFrame(using geometry: IslandGeometry) -> CGRect? {
        guard !awaitsSurface, let screen, let layout, let current = targetContentLayout?.expandedSize else { return nil }
        let reserved = outgoingSize.map { enclosing($0, current) } ?? current
        let bounded = layout.resolvedExpandedSize(fitting: reserved, permitsGrowth: true)
        return geometry.panelFrame(for: screen, layout: layout, reservedExpandedSize: bounded,
                                   adornmentReserveHalfWidth: adornmentReserveHalfWidth)
    }

    private func enclosing(_ first: IslandSize, _ second: IslandSize) -> IslandSize {
        IslandSize(width: max(first.width, second.width), height: max(first.height, second.height))
    }
}

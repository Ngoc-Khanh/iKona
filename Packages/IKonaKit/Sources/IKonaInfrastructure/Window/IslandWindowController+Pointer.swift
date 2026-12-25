import AppKit
import IKonaDomain

extension IslandWindowController {
    public func pointerInsideChanges() async -> AsyncStream<Bool> {
        pointerStreams.insideChanges()
    }

    public func pointerRegionChanges() async -> AsyncStream<IslandHoverRegion?> {
        pointerStreams.regionChanges()
    }

    public func pointerUpdates() async -> AsyncStream<IslandPointerUpdate> {
        pointerStreams.updates()
    }

    func updatePointerInside(
        at point: CGPoint? = nil, isFromMovement: Bool = false, expandedSizeChanged: Bool = false
    ) {
        guard let layout = contentLayout else { return }
        let point = point ?? pointerLocation()
        let islandRect = restingRect(in: layout)
        // On the lock screen the island only shows status: it neither reacts to the pointer nor takes clicks.
        let region = isOnLockScreen ? nil : IslandGeometry.hoverRegion(
            of: point, in: islandRect, notchWidth: CGFloat(layout.notchWidth),
            leading: mode == .compact ? compactExtent.leading : 0,
            trailing: mode == .compact ? compactExtent.trailing : 0,
            bottom: mode == .compact ? compactExtent.bottom : 0, previous: pointerStreams.region
        )
        updateClickRouting(at: point, base: islandRect)
        pointerStreams.update(
            region: region, isFromMovement: isFromMovement && !isOnLockScreen,
            expandedSizeChanged: expandedSizeChanged && !isOnLockScreen
        )
    }

    /// The aside droplet's square. It takes clicks inside its circle and is not a hover region.
    public func setAsideHitRect(_ rect: CGRect?, layoutRevision: UInt64) {
        guard layout?.revision == layoutRevision, asideHitRect != rect else { return }
        asideHitRect = rect
        refreshClickRouting()
    }

    // Only the selected layout can arm hits, even while its predecessor is still drawing.
    func recordClickSample(_ compact: (row: CGRect, outline: CGPath)?, expandedMonitorOutline: CGPath?,
                           layoutRevision: UInt64, presentationRevision: UInt64) -> Bool {
        guard layout?.revision == layoutRevision else { return false }
        let compactChanged = compactHitState.record(compact, revision: presentationRevision)
        let expandedChanged = expandedHitState.record(expandedMonitorOutline, revision: presentationRevision)
        return mode == .compact ? compactChanged : isExpandedMonitor && expandedChanged
    }

    func clearClickSamples() {
        compactHitState.clearForLayoutChange()
        expandedHitState.clearForLayoutChange()
        asideHitRect = nil
        refreshClickRouting()
    }

    // A frame sample changes click routing only; it isn't evidence of fresh pointer movement.
    func refreshClickRouting() {
        guard let layout = contentLayout else { return }
        updateClickRouting(at: pointerLocation(), base: restingRect(in: layout))
    }

    /// The island without its extra compact room, as wide as the host draws a pill.
    private func restingRect(in layout: IslandLayout) -> CGRect {
        let width = layout.hasNotch ? nil : pillWidth.map { min(Double($0), layout.compactSize.width) }
        return geometry.islandRect(for: mode, layout: width.map(layout.withCompactWidth) ?? layout, panelFrame: panel.frame)
    }

    private func updateClickRouting(at point: CGPoint, base: CGRect) {
        let localPoint = CGPoint(x: point.x - panel.frame.midX, y: panel.frame.maxY - point.y)
        let isInside: Bool
        if isExpandedMonitor {
            isInside = expandedHitState.region?.contains(localPoint) == true
        } else {
            let isInsideWing = mode == .compact && compactHitState.region.map { region in
                IslandGeometry.contains(localPoint, in: region.row) && region.outline.contains(localPoint)
            } == true
            isInside = IslandGeometry.contains(point, in: base) || isInsideWing
        }
        let isOverDroplet = asideHitRect.map { hypot(localPoint.x - $0.midX, localPoint.y - $0.midY) <= $0.width / 2 } == true
        let ignores = isOnLockScreen || Self.ignoresMouseEvents(mode: mode, isPointerInside: isInside || isOverDroplet)
        if panel.ignoresMouseEvents != ignores { panel.ignoresMouseEvents = ignores }
    }
}

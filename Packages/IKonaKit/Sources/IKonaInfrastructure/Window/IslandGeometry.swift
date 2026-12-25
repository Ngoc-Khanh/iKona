import CoreGraphics
import IKonaDomain

/// Where the island goes and how big it is. Pure: no AppKit, fully unit-tested.
public nonisolated struct IslandGeometry: Sendable {
    public init() {}

    /// `.automatic` and `.all`: the screen with a notch, else the main screen. `.mainDisplay`: the main screen.
    /// Either falls back to the first screen. `.specific`: that display, or `.automatic` while it is unplugged.
    public func selectScreen(_ screens: [ScreenDescriptor], display: IslandDisplay) -> ScreenDescriptor? {
        switch display {
        case .automatic, .all:
            screens.first { $0.notchSize != nil } ?? screens.first(where: \.isMain) ?? screens.first
        case .mainDisplay:
            screens.first(where: \.isMain) ?? screens.first
        case .specific(let display):
            screens.first { $0.displayID == display.id } ?? selectScreen(screens, display: .automatic)
        }
    }

    public func layout(for screen: ScreenDescriptor, revision: UInt64 = 0) -> IslandLayout {
        let expanded = IslandSize(expandedSize(notch: screen.notchSize ?? .zero))
        let notch = screen.notchSize
        let compact = notch.map {
            IslandSize(width: $0.width + 2 * IslandMetrics.compactSideWidth, height: $0.height)
        } ?? IslandSize(IslandMetrics.floatingCompactSize)
        let maximum = IslandSize(
            width: max(compact.width, screen.frame.width - 2 * IslandMetrics.overshootMargin),
            height: max(compact.height, screen.frame.height - topInset(hasNotch: notch != nil) - IslandMetrics.overshootMargin)
        )
        return IslandLayout(
            compactSize: compact,
            expandedSize: expanded,
            notchWidth: Double(notch?.width ?? 0),
            restingPadding: IslandSize(IslandMetrics.restingPadding),
            maximumExpandedSize: maximum, revision: revision, screenWidth: screen.frame.width,
            displayID: screen.displayID
        )
    }

    /// The notch plus `expandedGrowth`, at least `minimumExpandedSize`.
    private func expandedSize(notch: CGSize) -> CGSize {
        CGSize(
            width: max(notch.width + IslandMetrics.expandedGrowth.width, IslandMetrics.minimumExpandedSize.width),
            height: max(notch.height + IslandMetrics.expandedGrowth.height, IslandMetrics.minimumExpandedSize.height)
        )
    }

    /// Centres the panel at the top of `screen`, with overshoot room around the expanded island or the widest
    /// compact island, and room beside the compact one for its droplets, whichever is wider.
    public func panelFrame(for screen: ScreenDescriptor, layout: IslandLayout) -> CGRect {
        panelFrame(for: screen, layout: layout, reservedExpandedSize: layout.expandedSize)
    }

    func panelFrame(
        for screen: ScreenDescriptor, layout: IslandLayout, reservedExpandedSize: IslandSize,
        adornmentReserveHalfWidth: CGFloat = 0
    ) -> CGRect {
        let margin = max(IslandMetrics.overshootMargin, IslandMetrics.backdropOutset)
        let compactWidth = CGFloat(layout.compactSize.width) + 2 * CGFloat(IslandLayout.maximumCompactExtent)
        let bodyReserve = max(CGFloat(reservedExpandedSize.width), CGFloat(layout.expandedSize.width), compactWidth) + 2 * margin
        let besideCompact = CGFloat(layout.compactSize.width) + 2 * IslandMetrics.adornmentReserve
        let standingReserve = max(bodyReserve, min(screen.frame.width, besideCompact))
        let width = adornmentReserveHalfWidth > 0
            ? min(screen.frame.width, max(standingReserve, 2 * adornmentReserveHalfWidth)) : standingReserve
        let height = max(CGFloat(reservedExpandedSize.height), CGFloat(layout.expandedSize.height))
            + margin + IslandMetrics.pullReserve
        return CGRect(
            x: screen.frame.midX - width / 2,
            y: screen.frame.maxY - topInset(hasNotch: layout.hasNotch) - height,
            width: width,
            height: height
        )
    }

    private func topInset(hasNotch: Bool) -> CGFloat {
        hasNotch ? 0 : IslandMetrics.floatingTopInset
    }

    /// Bounds the horizontal hover hit area to the compact room reserved by the panel.
    static func clampedCompactExtent(
        leading: CGFloat, trailing: CGFloat, bottom: CGFloat
    ) -> (leading: CGFloat, trailing: CGFloat, bottom: CGFloat) {
        let maximum = CGFloat(IslandLayout.maximumCompactExtent)
        return (min(max(0, leading), maximum), min(max(0, trailing), maximum), bottom)
    }

    /// Includes the top edge so a pointer pinned to the screen edge still hovers the island.
    static func contains(_ point: CGPoint, in rect: CGRect) -> Bool {
        !rect.isEmpty && point.x >= rect.minX && point.x < rect.maxX
            && point.y >= rect.minY && point.y <= rect.maxY
    }

    /// The region of `rect` under `point` by the island's columns: left of the centred notch, the notch,
    /// or right of it; `nil` outside `rect`. Without a notch the island splits into two halves.
    static func hoverRegion(
        of point: CGPoint, in rect: CGRect, notchWidth: CGFloat,
        leading: CGFloat = 0, trailing: CGFloat = 0, bottom: CGFloat = 0,
        previous: IslandHoverRegion? = nil
    ) -> IslandHoverRegion? {
        let visible = CGRect(
            x: rect.minX - leading, y: rect.minY - bottom,
            width: rect.width + leading + trailing, height: rect.height + bottom
        )
        guard contains(point, in: visible) else { return nil }
        // Reading the line below either icon keeps that side active, even directly below the notch.
        if point.y < rect.minY, let previous { return previous }
        if point.x < rect.midX - notchWidth / 2 { return .leading }
        if point.x < rect.midX + notchWidth / 2 { return .center }
        return .trailing
    }

    /// The visible island inside `panelFrame` for `mode`. A hidden island is the notch it rests behind, or
    /// empty on a screen without one.
    public func islandRect(for mode: IslandMode, layout: IslandLayout, panelFrame: CGRect) -> CGRect {
        guard mode != .hidden || layout.hasNotch else { return .zero }
        let size = layout.size(for: mode)
        let width = CGFloat(size.width)
        let height = CGFloat(size.height)
        return CGRect(x: panelFrame.midX - width / 2, y: panelFrame.maxY - height, width: width, height: height)
    }
}

private nonisolated extension IslandSize {
    init(_ size: CGSize) {
        self.init(width: Double(size.width), height: Double(size.height))
    }
}

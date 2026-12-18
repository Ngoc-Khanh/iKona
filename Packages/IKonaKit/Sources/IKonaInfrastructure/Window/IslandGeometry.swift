import CoreGraphics
import IKonaDomain

/// Where the island goes and how big it is. Pure: no AppKit, fully unit-tested.
public nonisolated struct IslandGeometry: Sendable {
    public init() {}

    /// `.automatic`: the screen with a notch, else the main screen. `.mainDisplay`: the main screen.
    /// Either falls back to the first screen.
    public func selectScreen(_ screens: [ScreenDescriptor], display: IslandDisplay) -> ScreenDescriptor? {
        switch display {
        case .automatic:
            screens.first { $0.notchSize != nil } ?? screens.first(where: \.isMain) ?? screens.first
        case .mainDisplay:
            screens.first(where: \.isMain) ?? screens.first
        }
    }

    public func layout(for screen: ScreenDescriptor) -> IslandLayout {
        let expanded = IslandSize(expandedSize(notch: screen.notchSize ?? .zero))
        guard let notch = screen.notchSize else {
            return IslandLayout(
                compactSize: IslandSize(IslandMetrics.floatingCompactSize),
                expandedSize: expanded,
                notchWidth: 0
            )
        }
        let compact = IslandSize(
            width: Double(notch.width + 2 * IslandMetrics.compactSideWidth),
            height: Double(notch.height)
        )
        return IslandLayout(
            compactSize: compact,
            expandedSize: expanded,
            notchWidth: Double(notch.width),
            restingPadding: IslandSize(IslandMetrics.restingPadding)
        )
    }

    /// The notch plus `expandedGrowth`, at least `minimumExpandedSize`.
    private func expandedSize(notch: CGSize) -> CGSize {
        CGSize(
            width: max(notch.width + IslandMetrics.expandedGrowth.width, IslandMetrics.minimumExpandedSize.width),
            height: max(notch.height + IslandMetrics.expandedGrowth.height, IslandMetrics.minimumExpandedSize.height)
        )
    }

    /// Centres the panel at the top of `screen`, with overshoot room around the expanded island
    /// or the widest compact island, whichever is wider.
    public func panelFrame(for screen: ScreenDescriptor, layout: IslandLayout) -> CGRect {
        let margin = IslandMetrics.overshootMargin
        let compactWidth = CGFloat(layout.compactSize.width) + 2 * CGFloat(IslandLayout.maximumCompactExtent)
        let width = max(CGFloat(layout.expandedSize.width), compactWidth) + 2 * margin
        let height = CGFloat(layout.expandedSize.height) + margin
        let topInset = layout.hasNotch ? 0 : IslandMetrics.floatingTopInset
        return CGRect(
            x: screen.frame.midX - width / 2,
            y: screen.frame.maxY - topInset - height,
            width: width,
            height: height
        )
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

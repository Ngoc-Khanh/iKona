import CoreGraphics
import IKonaDomain

/// The compact island on a screen without a notch: as wide as its content, up to the screen's compact width.
enum IslandPill {
    /// `layout` with the width the pill is drawn at. A line below (`roomBelow`) needs the full width, and an
    /// island beside a notch never changes.
    static func layout(_ layout: IslandLayout, contentWidth: CGFloat, roomBelow: CGFloat) -> IslandLayout {
        guard !layout.hasNotch, roomBelow <= 0 else { return layout }
        let side = IslandSpacing.compactInset + contentWidth + IslandSpacing.pillInnerInset
        return layout.withCompactWidth(min(Double(2 * side), layout.compactSize.width))
    }
}

/// What the window needs to follow the drawn compact island.
struct IslandCompactOutline: Equatable {
    let extent: IslandCompactExtent
    /// `nil` beside a notch, where the width never changes.
    let pillWidth: CGFloat?
}

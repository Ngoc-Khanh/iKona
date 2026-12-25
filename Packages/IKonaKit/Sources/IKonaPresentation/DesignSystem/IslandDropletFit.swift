import SwiftUI

/// Fits a droplet to the compact row it comes out of. The droplet is designed for a 38 pt row; a shorter one
/// draws all of it smaller, so it never stands taller than the island.
struct IslandDropletFit: Equatable {
    static let designed = Self(rowHeight: designedRowHeight, hasNotch: true)
    private static let designedRowHeight: CGFloat = 38

    let scale: CGFloat
    /// The widest circle in mask points. Bounded on a pill: its top is not the screen's edge, so a lump taller
    /// than the row would be cut flat there. Beside a notch the lump may run past the screen's edge.
    let maximumRadius: CGFloat
    private let hasNotch: Bool

    init(rowHeight: CGFloat, hasNotch: Bool) {
        scale = Self.scale(rowHeight: rowHeight)
        maximumRadius = hasNotch || rowHeight <= 0 ? .infinity : rowHeight / 2 / scale
        self.hasNotch = hasNotch
    }

    /// How much of the body's end is drawn for `neck` to join. On a pill it comes and goes with the neck, because
    /// an open card's rounder corner does not cover it.
    func anchorShare(neck: CGFloat) -> CGFloat {
        hasNotch ? 1 : min(1, max(0, neck) / IslandDroplet.threadNeck)
    }

    static func scale(rowHeight: CGFloat) -> CGFloat {
        rowHeight > 0 ? min(1, rowHeight / designedRowHeight) : 1
    }
}

extension EnvironmentValues {
    @Entry var islandDropletFit = IslandDropletFit.designed
}

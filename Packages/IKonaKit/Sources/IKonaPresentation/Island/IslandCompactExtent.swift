import CoreGraphics
import IKonaDomain
import SwiftUI

/// Room compact content asks for beyond the compact island: wider on either side, taller below. While it
/// is compact, the island grows by the largest request for each edge, keeps the notch centred, and lays
/// out `IslandContentProvider.compactBottom(for:)` in the room below. The leading and trailing content
/// keep their place beside the notch; they draw into the room beside them themselves, for example with an
/// overlay offset past their outer edge.
public nonisolated struct IslandCompactExtent: Equatable, Sendable {
    public static let zero = IslandCompactExtent()

    public var leading: CGFloat
    public var trailing: CGFloat
    public var bottom: CGFloat

    public init(leading: CGFloat = 0, trailing: CGFloat = 0, bottom: CGFloat = 0) {
        self.leading = leading
        self.trailing = trailing
        self.bottom = bottom
    }

    /// Keeps the side requests within the room reserved by the window.
    var clamped: IslandCompactExtent {
        let maximum = CGFloat(IslandLayout.maximumCompactExtent)
        return IslandCompactExtent(
            leading: min(max(0, leading), maximum),
            trailing: min(max(0, trailing), maximum),
            bottom: bottom
        )
    }

    /// The swell scales both the body and its offset from the notch centre, so the farther edge sets the limit.
    static func limitedHorizontalScale(
        _ scale: CGFloat, bodyWidth: CGFloat, centerOffset: CGFloat, compactWidth: CGFloat
    ) -> CGFloat {
        let farEdge = bodyWidth / 2 + abs(centerOffset)
        guard farEdge > 0 else { return max(1, scale) }
        let reservedRoom = compactWidth / 2 + CGFloat(IslandLayout.maximumCompactExtent)
        return max(1, min(scale, reservedRoom / farEdge))
    }

    /// The largest request for each edge.
    public func union(_ other: IslandCompactExtent) -> IslandCompactExtent {
        IslandCompactExtent(
            leading: max(leading, other.leading),
            trailing: max(trailing, other.trailing),
            bottom: max(bottom, other.bottom)
        )
    }

    /// Whether any edge has more room than in `previous`, so the island opens rather than settles.
    public func grows(from previous: IslandCompactExtent) -> Bool {
        leading > previous.leading || trailing > previous.trailing || bottom > previous.bottom
    }
}

/// Collects the extents requested inside the compact content.
struct IslandCompactExtentKey: PreferenceKey {
    static let defaultValue = IslandCompactExtent.zero

    static func reduce(value: inout IslandCompactExtent, nextValue: () -> IslandCompactExtent) {
        value = value.union(nextValue())
    }
}

public extension View {
    /// Asks the compact island for `extent` extra room while this view is part of its compact content.
    /// The island animates the change; the view fills the room it gets.
    func islandCompactExtent(_ extent: IslandCompactExtent) -> some View {
        preference(key: IslandCompactExtentKey.self, value: extent)
    }
}

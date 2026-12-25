import CoreGraphics
import IKonaDomain

nonisolated struct IslandSharedElementSlotID: Hashable {
    let element: IslandSharedElement
    let mode: IslandMode
}

/// A slot's frame in island coordinates: x from the island's centre, y from its top.
nonisolated struct IslandSharedElementSlotFrame: Equatable {
    /// The coordinate space of a content layer, before the layer's scale and offset.
    static let layerSpace = "islandContentLayer"

    let frame: CGRect
    let cornerRadius: CGFloat

    /// `layer` is the content layer's bounds in the slot's own coordinates.
    static func centred(slot: CGSize, layer: CGRect) -> CGRect {
        CGRect(x: -layer.midX, y: -layer.minY, width: slot.width, height: slot.height)
    }
}

/// Where the host draws a shared element now.
nonisolated struct IslandSharedElementPlacement: Equatable {
    let slot: IslandSharedElementSlotFrame
    /// The mode of the slot the element sits in.
    let mode: IslandMode
    let isVisible: Bool

    /// The content mode the elements follow. An open card held for another activity is still on screen
    /// after the island has turned compact, so its elements stay in it and leave with it.
    static func contentMode(_ mode: IslandMode, lastDrawnMode: IslandMode, isHeld: Bool) -> IslandMode {
        isHeld && mode == .compact && lastDrawnMode == .expanded ? .hidden : mode
    }

    /// A hidden element stays where it was last drawn, so it fades with that content.
    static func resolve(
        compact: IslandSharedElementSlotFrame?, expanded: IslandSharedElementSlotFrame?,
        contentMode: IslandMode, lastDrawnMode: IslandMode
    ) -> IslandSharedElementPlacement? {
        func place(_ slot: IslandSharedElementSlotFrame?, _ mode: IslandMode) -> IslandSharedElementPlacement? {
            slot.map { .init(slot: $0, mode: mode, isVisible: contentMode != .hidden) }
        }
        return switch contentMode {
        case .compact: place(compact, .compact)
        case .expanded: place(expanded, .expanded)
        case .hidden:
            lastDrawnMode == .compact
                ? place(compact, .compact) ?? place(expanded, .expanded)
                : place(expanded, .expanded) ?? place(compact, .compact)
        }
    }

    /// Part of the element's view identity: under Reduce Motion it fades in at a new place, not travels.
    static func identity(of mode: IslandMode, reduceMotion: Bool) -> IslandMode? {
        reduceMotion ? mode : nil
    }
}

import IKonaDomain

/// Visual state only: keep the outgoing compact widget mounted until the outline closes.
struct IslandWidgetSwap {
    struct Input: Equatable {
        let activity: IslandActivity?
        let mode: IslandMode
        let reduceMotion: Bool
        let declaredExtent: IslandCompactExtent?
    }

    private(set) var activity: IslandActivity?
    private var pending: IslandActivity?
    private var pendingExtent: IslandCompactExtent?
    private var hasClosed = false
    private var declaredExtent = IslandCompactExtent.zero
    private var preferredExtent = IslandCompactExtent.zero
    private var mode = IslandMode.hidden
    private var generation = 0

    var isClosing: Bool { pending != nil }
    var extent: IslandCompactExtent {
        mode == .compact && !isClosing ? declaredExtent.union(preferredExtent).clamped : .zero
    }

    mutating func setPreferredExtent(_ extent: IslandCompactExtent, for activityID: String) {
        guard activity?.id == activityID else { return }
        preferredExtent = extent
    }

    static func closedWidth(for layout: IslandLayout) -> Double {
        layout.hasNotch ? layout.notchWidth : layout.compactSize.height
    }

    /// Only a change of widget between two compact states pinches the outline.
    @discardableResult
    mutating func update(
        _ next: IslandActivity?, mode: IslandMode, reduceMotion: Bool,
        declaredExtent: IslandCompactExtent? = .zero
    ) -> Int? {
        let wasCompact = self.mode == .compact
        self.mode = mode
        guard wasCompact, mode == .compact, !reduceMotion,
              let activity, let next, activity.kind != next.kind else {
            show(next, extent: declaredExtent)
            return nil
        }
        let alreadyClosing = isClosing
        pending = next
        pendingExtent = declaredExtent
        if alreadyClosing {
            revealIfReady()
            return nil
        }
        generation += 1
        return generation
    }

    mutating func finish(_ ticket: Int) {
        guard ticket == generation, isClosing else { return }
        hasClosed = true
        revealIfReady()
    }

    private mutating func revealIfReady() {
        guard hasClosed, let pending, let pendingExtent else { return }
        show(pending, extent: pendingExtent)
    }

    private mutating func show(_ next: IslandActivity?, extent: IslandCompactExtent?) {
        if activity?.id != next?.id {
            preferredExtent = .zero
            declaredExtent = .zero
        }
        activity = next
        if let extent { declaredExtent = extent }
        pending = nil
        pendingExtent = nil
        hasClosed = false
    }
}

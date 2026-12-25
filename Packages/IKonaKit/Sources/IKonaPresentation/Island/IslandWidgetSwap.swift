import CoreGraphics
import IKonaDomain

/// Visual state only: keep the outgoing widget mounted until the outline is ready for the next one.
struct IslandWidgetSwap {
    /// The side of a provider that does not say how wide its compact content is.
    static let defaultContentWidth: CGFloat = 31

    /// How the outline moves while the outgoing widget leaves.
    enum Handoff {
        /// Compact: closes onto the notch, then reopens around the next widget.
        case pinch
        /// A compact alert in or out: goes to the next width in one spring while the outgoing content fades.
        case glide
        /// Compact Monitor: goes straight to the next widget's size once its droplets are back in.
        case direct
        /// Expanded: the card draws in with the outline before the next widget, or nothing, takes its place.
        case collapse
    }

    private struct Pending {
        let activity: IslandActivity?
        let extent: IslandCompactExtent?
        let contentWidth: CGFloat?
    }

    struct Input: Equatable {
        let activity: IslandActivity?
        let mode: IslandMode
        let reduceMotion: Bool
        let declaredExtent: IslandCompactExtent?
        let contentWidth: CGFloat?
    }

    private(set) var activity: IslandActivity?
    private(set) var handoff: Handoff?
    /// The handoff that brought in the current widget, which decides how soon it shows.
    private(set) var arrival: Handoff?
    private var pending: Pending?
    private var hasClosed = false
    private var declaredExtent = IslandCompactExtent.zero
    private var preferredExtent = IslandCompactExtent.zero
    private var restingContentWidth = Self.defaultContentWidth
    /// The compact room a pill had when it hid: it fades at the size it was.
    private(set) var leavingExtent = IslandCompactExtent.zero
    private var mode = IslandMode.hidden
    private var cameFromHidden = false
    private var hasFaded = true
    private var generation = 0

    var isClosing: Bool { handoff != nil }
    /// The outline is only as wide as the notch: closed between two widgets, or still closed after the lock
    /// screen, whose indicator has a window of its own.
    var isOnNotch: Bool { handoff == .pinch || activity?.kind == .lockScreen }
    var extent: IslandCompactExtent {
        guard mode == .compact else { return .zero }
        return switch handoff {
        case nil: declaredExtent.union(preferredExtent).clamped
        case .pinch: .zero
        case .direct, .collapse: (pending?.extent ?? .zero).clamped
        // Holds still until the next room is known: heading anywhere else first would double back.
        case .glide: (pending?.extent ?? declaredExtent.union(preferredExtent)).clamped
        }
    }

    /// The compact content width a pill is drawn for, which moves together with `extent`.
    var contentWidth: CGFloat {
        let next: CGFloat? = switch handoff {
        case nil, .pinch: nil
        case .direct, .collapse: pending?.contentWidth
        case .glide: pending?.extent == nil ? nil : pending?.contentWidth
        }
        return next ?? restingContentWidth
    }

    /// A pill that had left the screen fades in at its size; one still fading out moves on from where it is.
    var appearsInPlace: Bool {
        hasFaded && (mode == .hidden || (mode == .compact && cameFromHidden))
    }

    /// The hide animation is over.
    mutating func finishFading() {
        if mode == .hidden { hasFaded = true }
    }

    mutating func setPreferredExtent(_ extent: IslandCompactExtent, for activityID: String) {
        guard activity?.id == activityID else { return }
        preferredExtent = extent
    }

    static func closedWidth(for layout: IslandLayout) -> Double {
        layout.hasNotch ? layout.notchWidth : layout.compactSize.height
    }

    func interactiveCompactWidth(mode: IslandMode, requested: IslandActivity?, baseWidth: CGFloat) -> CGFloat? {
        // A click opens a compact alert, so like Monitor it takes clicks across the room it asked for.
        guard mode == .compact, !isClosing, activity?.kind == .monitor || activity?.alertStyle == .compact,
              activity?.id == requested?.id else { return nil }
        return baseWidth + extent.leading + extent.trailing
    }

    /// Returns a ticket for `finish(_:)` when the outgoing widget has to leave before the next one shows.
    @discardableResult
    mutating func update(
        _ next: IslandActivity?, mode: IslandMode, reduceMotion: Bool,
        declaredExtent: IslandCompactExtent? = .zero, contentWidth: CGFloat? = nil
    ) -> Int? {
        let handoff = reduceMotion ? nil : handoff(to: next, in: mode)
        leave(for: next, in: mode)
        guard let handoff else {
            show(next, extent: declaredExtent, contentWidth: contentWidth)
            return nil
        }
        let alreadyClosing = isClosing
        self.handoff = handoff
        pending = Pending(activity: next, extent: declaredExtent, contentWidth: contentWidth)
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

    private func handoff(to next: IslandActivity?, in mode: IslandMode) -> Handoff? {
        guard let activity, activity.kind != .lockScreen, next?.kind != .lockScreen else { return nil }
        if self.mode == .expanded || handoff == .collapse {
            // Only an island with nothing to show hides here; a concealed one keeps its activity and never waits.
            let collapses = next == nil ? mode == .hidden : mode == .compact
            return collapses && next?.id != activity.id ? .collapse : nil
        }
        guard self.mode == .compact, mode == .compact, let next, activity.kind != next.kind else { return nil }
        if activity.kind == .monitor { return .direct }
        // A glide already under way never closes: a change of target carries on from where the outline is.
        let glides = handoff == .glide || activity.alertStyle == .compact || next.alertStyle == .compact
        return glides ? .glide : .pinch
    }

    private mutating func revealIfReady() {
        guard hasClosed, let pending, let extent = pending.extent else { return }
        show(pending.activity, extent: extent, contentWidth: pending.contentWidth)
    }

    /// Takes over the new mode, keeping what a hiding pill still draws.
    private mutating func leave(for next: IslandActivity?, in mode: IslandMode) {
        if mode != self.mode {
            leavingExtent = self.mode == .compact && mode == .hidden ? extent : .zero
            cameFromHidden = self.mode == .hidden
            if mode == .hidden {
                restingContentWidth = contentWidth
                hasFaded = false
            }
        } else if mode == .compact, next?.id != activity?.id {
            cameFromHidden = false
        }
        self.mode = mode
    }

    private mutating func show(_ next: IslandActivity?, extent: IslandCompactExtent?, contentWidth: CGFloat?) {
        // The content a glide turned back to fades in on the glide's range, from where it was.
        if handoff == .glide { arrival = handoff }
        if activity?.id != next?.id {
            arrival = handoff
            preferredExtent = .zero
            declaredExtent = .zero
        }
        activity = next
        if let extent { declaredExtent = extent }
        if mode != .hidden, let contentWidth { restingContentWidth = contentWidth }
        pending = nil
        handoff = nil
        hasClosed = false
    }
}

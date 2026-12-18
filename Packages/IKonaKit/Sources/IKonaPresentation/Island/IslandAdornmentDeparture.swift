import IKonaDomain

/// Visual state only: while a compact activity's adornment (such as a droplet badge) is out, keep that
/// compact island on screen when the activity leaves, so the adornment goes back in with its own motion
/// before the island closes or hands off to another widget. Opening the island never waits.
struct IslandAdornmentDeparture {
    struct Frame: Equatable {
        let activity: IslandActivity?
        let mode: IslandMode
    }

    /// Longest wait for the adornment, in case it never reports that it is back in.
    static let maximumWait = Duration.milliseconds(1500)

    /// What the island draws: the requested frame, or the leaving compact one while holding.
    private(set) var shown = Frame(activity: nil, mode: .hidden)
    private var requested: Frame?
    private(set) var generation = 0

    var isHolding: Bool { requested != nil }

    /// Returns a ticket when a hold starts, for `release(_:)` after `maximumWait`.
    /// - Parameter keepsIslandOnScreen: whether the hidden island stays drawn (behind the notch);
    ///   an island that leaves the screen when hidden has nothing to wait for.
    @discardableResult
    mutating func update(_ next: Frame, adornmentIsOut: Bool, keepsIslandOnScreen: Bool) -> Int? {
        guard leaves(to: next, keepsIslandOnScreen: keepsIslandOnScreen), adornmentIsOut || isHolding else {
            requested = nil
            shown = next
            return nil
        }
        let alreadyHolding = isHolding
        requested = next
        guard !alreadyHolding else { return nil }
        generation += 1
        return generation
    }

    /// Shows the latest request once the adornment is back in.
    mutating func release() {
        guard let requested else { return }
        shown = requested
        self.requested = nil
    }

    /// Releases the hold that returned `ticket`, if it is still the current one.
    mutating func release(_ ticket: Int) {
        guard ticket == generation else { return }
        release()
    }

    private func leaves(to next: Frame, keepsIslandOnScreen: Bool) -> Bool {
        guard shown.mode == .compact, shown.activity != nil else { return false }
        return switch next.mode {
        case .expanded: false
        case .compact: next.activity?.id != shown.activity?.id
        case .hidden: keepsIslandOnScreen
        }
    }
}

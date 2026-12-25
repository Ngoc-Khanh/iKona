import IKonaDomain

/// Visual state only: keeps what the island draws on screen while a piece beside it goes back in. A
/// leaving compact island waits for its adornment (such as a droplet badge); a leaving alert gives the
/// aside droplet a short lead. Opening the island never waits for an adornment.
struct IslandAdornmentDeparture {
    struct Frame: Equatable {
        let activity: IslandActivity?
        let mode: IslandMode
        var isConcealed = false
        /// The activity in the droplet beside an alert.
        var asideID: IslandActivity.ID? = nil
    }

    /// Longest wait for the adornment, in case it never reports that it is back in.
    static let maximumWait = Duration.milliseconds(1500)
    /// How long a leaving alert stays while the droplet beside it starts back.
    static let dropletLead = Duration.milliseconds(150)

    private enum Hold { case adornment, droplet }

    /// What the island draws: the requested frame, or the leaving one while holding.
    private(set) var shown = Frame(activity: nil, mode: .hidden)
    private var requested: Frame?
    private var hold: Hold?
    private(set) var generation = 0

    var isHolding: Bool { hold != nil }
    var wait: Duration { hold == .droplet ? Self.dropletLead : Self.maximumWait }

    /// Returns a ticket when a hold starts, for `release(_:)` after `wait`.
    /// - Parameter keepsIslandOnScreen: whether the hidden island stays drawn (behind the notch);
    ///   an island that leaves the screen when hidden has nothing to wait for.
    @discardableResult
    mutating func update(_ next: Frame, adornmentIsOut: Bool, keepsIslandOnScreen: Bool,
                         reduceMotion: Bool = false) -> Int? {
        guard let needed = holdNeeded(for: next, adornmentIsOut: adornmentIsOut,
                                      keepsIslandOnScreen: keepsIslandOnScreen, reduceMotion: reduceMotion) else {
            requested = nil
            hold = nil
            shown = next
            return nil
        }
        requested = next
        guard needed != hold else { return nil }
        hold = needed
        generation += 1
        return generation
    }

    /// Shows the latest request.
    mutating func release() {
        guard let requested else { return }
        shown = requested
        self.requested = nil
        hold = nil
    }

    /// The adornment is back in. A wait for the droplet runs its own time.
    mutating func releaseAdornment() {
        guard hold == .adornment else { return }
        release()
    }

    /// Releases the hold that returned `ticket`, if it is still the current one.
    mutating func release(_ ticket: Int) {
        guard ticket == generation else { return }
        release()
    }

    private func holdNeeded(for next: Frame, adornmentIsOut: Bool, keepsIslandOnScreen: Bool,
                            reduceMotion: Bool) -> Hold? {
        // The adornment's wait comes first: it outlasts the droplet's lead, which would cut its exit short.
        if leaves(to: next, keepsIslandOnScreen: keepsIslandOnScreen), adornmentIsOut || hold == .adornment {
            return .adornment
        }
        if !reduceMotion, dropletLeaves(to: next) { return .droplet }
        return nil
    }

    /// Another alert taking the island does not wait, even one whose kind empties the droplet.
    private func dropletLeaves(to next: Frame) -> Bool {
        shown.asideID != nil && next.asideID == nil && !next.isConcealed && next.activity?.alertStyle == nil
            && next.activity?.id != shown.activity?.id && next.activity?.kind != .lockScreen
    }

    private func leaves(to next: Frame, keepsIslandOnScreen: Bool) -> Bool {
        guard !next.isConcealed, next.activity?.kind != .lockScreen, shown.mode == .compact, shown.activity != nil else { return false }
        return switch next.mode {
        case .expanded: false
        case .compact: next.activity?.id != shown.activity?.id
        case .hidden: keepsIslandOnScreen || shown.activity?.kind == .monitor
        }
    }
}

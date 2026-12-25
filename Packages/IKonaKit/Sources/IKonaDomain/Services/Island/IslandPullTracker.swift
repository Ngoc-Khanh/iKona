/// Decides what a pull on the open island amounts to: its direction, how far it is and whether letting
/// go switches the content.
public struct IslandPullTracker: Sendable {
    /// Travel that arms the switch, and the travel below which an armed pull no longer switches. The gap
    /// keeps a hand resting at the edge from flickering between the two.
    public static let armingTravel = 80.0
    public static let disarmingTravel = 68.0
    /// The travel one wheel notch stands for: two switch, one does not.
    public static let wheelNotch = 64.0

    private var isTracking = false
    private var direction: IslandPullDirection?
    private var position = 0.0
    private var lowest = 0.0
    private var isArmed = false

    public init() {}

    /// The pull after `input`, or `nil` while there is none.
    public mutating func apply(_ input: IslandPullInput) -> IslandPull? {
        switch input {
        case .began:
            self = IslandPullTracker()
            isTracking = true
            return nil
        case .moved(let delta):
            return move(by: delta)
        case .ended:
            return finish(.released)
        case .cancelled:
            return finish(.cancelled)
        case .clicked:
            // Pressing a wheel often turns it a little; the click replaces that turn.
            self = IslandPullTracker()
            return IslandPull(direction: .down, travel: 0, phase: .clicked)
        }
    }

    private var travel: Double { position - lowest }

    private mutating func move(by delta: Double) -> IslandPull? {
        guard isTracking, delta != 0 || direction != nil else { return nil }
        let direction = direction ?? (delta > 0 ? .down : .up)
        self.direction = direction
        position += direction == .down ? delta : -delta
        lowest = min(lowest, position)
        isArmed = travel >= (isArmed ? Self.disarmingTravel : Self.armingTravel)
        return pull(direction, phase: .pulling)
    }

    private mutating func finish(_ phase: IslandPull.Phase) -> IslandPull? {
        defer { self = IslandPullTracker() }
        guard let direction else { return nil }
        if phase == .cancelled { isArmed = false }
        return pull(direction, phase: phase)
    }

    private func pull(_ direction: IslandPullDirection, phase: IslandPull.Phase) -> IslandPull {
        IslandPull(direction: direction, travel: travel, isArmed: isArmed, phase: phase)
    }
}

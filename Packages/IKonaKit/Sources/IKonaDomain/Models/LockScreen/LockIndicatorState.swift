/// What the island's lock indicator shows. It outlives the lock itself by the unlock hold.
public enum LockIndicatorState: Sendable, Equatable {
    /// Not shown, or on its way out.
    case hidden
    case locked
    case unlocked
}

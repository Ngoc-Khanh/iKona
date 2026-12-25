/// How important an activity is when several compete for the island.
public enum ActivityPriority: Int, Sendable, Comparable, CaseIterable {
    /// Ambient information that never competes with anything else.
    case background
    case low
    case normal
    case high
    case critical

    public static func < (lhs: ActivityPriority, rhs: ActivityPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Whether iKona may read the user's events.
public enum CalendarAccess: Sendable, Equatable {
    case notDetermined
    /// Refused, restricted, or limited to adding events.
    case denied
    case granted
}

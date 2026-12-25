/// How an alert takes the island from whatever is open.
public enum IslandAlertStyle: Sendable, Equatable {
    /// A notice in the compact island; resting on it or a click opens it.
    case compact
    /// The island opens by itself, and leaving it with the pointer does not close it.
    case expanded
}

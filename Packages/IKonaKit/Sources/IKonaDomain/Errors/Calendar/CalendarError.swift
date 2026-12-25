public enum CalendarError: Error, Sendable, Equatable {
    /// The system could not ask the user for access.
    case accessRequestFailed
    /// No app opened the call, the event or the settings.
    case linkUnavailable
}

public enum IslandPreferencesError: Error, Sendable, Equatable {
    /// The hover delay lies outside `IslandPreferences.hoverDelayRange`.
    case hoverDelayOutOfRange
}

public enum MusicError: Error, Sendable, Equatable {
    /// The now-playing service could not be reached.
    case sourceUnavailable
    /// The playing app did not accept the command.
    case commandFailed
    /// The playing app could not be opened.
    case playerUnavailable
}

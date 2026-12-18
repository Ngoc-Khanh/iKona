public enum UpdateCheckError: Error, Sendable, Equatable {
    /// The release list could not be reached.
    case networkUnavailable
    /// The server answered with something that is not a release list.
    case invalidResponse
}

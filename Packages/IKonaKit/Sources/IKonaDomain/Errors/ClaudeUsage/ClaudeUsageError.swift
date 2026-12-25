/// Why the Claude limits could not be read.
public enum ClaudeUsageError: Error, Sendable, Equatable {
    case commandNotFound
    case notSignedIn
    case noSubscriptionLimits
    case timedOut
    case unreadableOutput
}

/// What iKona currently knows about the limits.
public struct ClaudeUsageSnapshot: Sendable, Equatable {
    /// The last successful reading, kept when a later one fails.
    public var usage: ClaudeUsage?
    /// Why the last reading failed, if it did.
    public var error: ClaudeUsageError?
    public var isRefreshing: Bool

    public init(usage: ClaudeUsage? = nil, error: ClaudeUsageError? = nil, isRefreshing: Bool = false) {
        self.usage = usage
        self.error = error
        self.isRefreshing = isRefreshing
    }
}

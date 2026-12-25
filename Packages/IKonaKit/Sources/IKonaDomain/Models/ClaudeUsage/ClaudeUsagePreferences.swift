public struct ClaudeUsagePreferences: Sendable, Equatable {
    public var isEnabled: Bool

    /// Keeps the usage on the island while Claude Code is in use and raises the limit alerts. Without it
    /// the usage opens only when asked for.
    public var isPinned: Bool

    public init(isEnabled: Bool, isPinned: Bool = false) {
        self.isEnabled = isEnabled
        self.isPinned = isPinned
    }

    /// Off: the feature runs an external process.
    public static let `default` = ClaudeUsagePreferences(isEnabled: false)
}

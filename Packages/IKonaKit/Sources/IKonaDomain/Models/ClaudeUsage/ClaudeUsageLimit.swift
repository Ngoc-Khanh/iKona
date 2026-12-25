import Foundation

/// One Claude subscription limit and how much of it is used.
public struct ClaudeUsageLimit: Sendable, Equatable, Identifiable {
    public enum Window: Sendable, Hashable {
        /// The rolling 5-hour limit.
        case session
        /// The weekly limit across all models.
        case week
        /// A weekly limit for one model, named as Claude Code names it.
        case modelWeek(String)
    }

    public let window: Window
    /// 0…1.
    public let used: Double
    public let resetsAt: Date?

    public var id: Window { window }

    public init(window: Window, used: Double, resetsAt: Date?) {
        self.window = window
        self.used = used
        self.resetsAt = resetsAt
    }
}

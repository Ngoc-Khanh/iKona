import Foundation

/// When a new reading is worth its cost, and whether Claude Code counts as in use.
public struct ClaudeUsageRefreshPolicy: Sendable {
    public enum Trigger: Sendable, Equatable {
        /// The regular schedule while Claude Code is in use.
        case periodic
        /// The user is looking at the numbers.
        case viewing
        /// The user asked for a reading.
        case manual
    }

    public static let interval: TimeInterval = 60
    public static let viewingMaximumAge: TimeInterval = 30
    public static let activityWindow: TimeInterval = 600

    public init() {}

    /// A reading costs a run of Claude Code, so the schedule takes one only when something was written
    /// since the last.
    public func isDue(lastAttempt: Date?, lastActivity: Date?, now: Date, trigger: Trigger) -> Bool {
        guard let lastAttempt else { return true }
        let age = now.timeIntervalSince(lastAttempt)
        switch trigger {
        case .manual:
            return true
        case .periodic:
            return age >= Self.interval && lastActivity.map { $0 > lastAttempt } == true
        case .viewing:
            return age >= Self.viewingMaximumAge
        }
    }

    /// How long until the schedule should look again.
    public func delay(lastAttempt: Date?, now: Date) -> TimeInterval {
        let remaining = lastAttempt.map { Self.interval - now.timeIntervalSince($0) } ?? 0
        return remaining > 0 ? remaining : Self.interval
    }

    public func isInUse(lastActivity: Date?, now: Date) -> Bool {
        guard let lastActivity else { return false }
        return now.timeIntervalSince(lastActivity) < Self.activityWindow
    }
}

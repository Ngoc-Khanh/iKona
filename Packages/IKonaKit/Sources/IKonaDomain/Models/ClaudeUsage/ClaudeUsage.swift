import Foundation

/// One reading of the Claude limits.
public struct ClaudeUsage: Sendable, Equatable {
    public enum Report: Sendable, Equatable {
        case limits([ClaudeUsageLimit])
        case costOnly
    }

    public let report: Report
    public var limits: [ClaudeUsageLimit] {
        if case .limits(let limits) = report { return limits }
        return []
    }

    public var isCostOnly: Bool { report == .costOnly }
    public let readAt: Date
    /// The subscription's name as Claude Code reports it, such as "pro".
    public let plan: String?

    public init(limits: [ClaudeUsageLimit], readAt: Date, plan: String? = nil) {
        self.init(report: .limits(limits), readAt: readAt, plan: plan)
    }

    public init(report: Report, readAt: Date, plan: String? = nil) {
        self.report = report
        self.readAt = readAt
        self.plan = report == .costOnly ? nil : plan
    }

    public var highest: ClaudeUsageLimit? {
        limits.max { $0.used < $1.used }
    }

    /// Without the limits that have reset by `now`.
    public func pruned(at now: Date) -> ClaudeUsage {
        guard !isCostOnly else { return self }
        return ClaudeUsage(limits: limits.filter { $0.resetsAt.map { $0 > now } ?? true }, readAt: readAt, plan: plan)
    }
}

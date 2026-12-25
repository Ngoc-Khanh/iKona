import IKonaDomain
import Foundation
import Testing

@Suite("ClaudeUsage")
struct ClaudeUsageTests {
    private let now = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test("the highest limit is the most used one")
    func highest() {
        let usage = ClaudeUsage(limits: [
            ClaudeUsageLimit(window: .session, used: 0.14, resetsAt: nil),
            ClaudeUsageLimit(window: .week, used: 0.25, resetsAt: nil),
        ], readAt: now)
        #expect(usage.highest?.window == .week)
    }

    @Test("pruning drops limits that have reset")
    func pruning() {
        let usage = ClaudeUsage(limits: [
            ClaudeUsageLimit(window: .session, used: 0.9, resetsAt: now),
            ClaudeUsageLimit(window: .week, used: 0.2, resetsAt: now + 60),
        ], readAt: now - 60)
        #expect(usage.pruned(at: now).limits.map(\.window) == [.week])
    }

    @Test("levels follow the warning colours", arguments: [
        (0.0, ClaudeUsageLevel.normal), (0.74, .normal), (0.75, .elevated),
        (0.90, .critical), (1.0, .exhausted),
    ])
    func levels(used: Double, expected: ClaudeUsageLevel) {
        #expect(ClaudeUsageLevel(used: used) == expected)
    }
}

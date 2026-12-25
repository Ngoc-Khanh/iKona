import IKonaDomain
import Foundation
import Testing

@Suite("ClaudeUsageAlertPolicy")
struct ClaudeUsageAlertPolicyTests {
    private let policy = ClaudeUsageAlertPolicy()
    private let now = Date(timeIntervalSinceReferenceDate: 0)

    private func usage(_ used: Double, resetsAt: Date? = nil, readAt: Date? = nil) -> ClaudeUsage {
        ClaudeUsage(
            limits: [ClaudeUsageLimit(window: .session, used: used, resetsAt: resetsAt)],
            readAt: readAt ?? now
        )
    }

    @Test("a first reading above a threshold alerts")
    func firstReading() {
        #expect(policy.crosses(previous: nil, current: usage(0.85)))
    }

    @Test("alerts once per threshold")
    func oncePerThreshold() {
        #expect(!policy.crosses(previous: usage(0.76), current: usage(0.85)))
        #expect(policy.crosses(previous: usage(0.85), current: usage(0.90)))
        #expect(!policy.crosses(previous: usage(0.5), current: usage(0.74)))
    }

    @Test("a new reset period alerts again")
    func newPeriod() {
        let previous = usage(0.9, resetsAt: now + 10)
        let current = usage(0.85, resetsAt: now + 18_000, readAt: now + 20)
        #expect(policy.crosses(previous: previous, current: current))
    }
}

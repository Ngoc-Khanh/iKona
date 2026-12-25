import IKonaDomain
import Foundation
import Testing

@Suite("ClaudeUsageRefreshPolicy")
struct ClaudeUsageRefreshPolicyTests {
    private let policy = ClaudeUsageRefreshPolicy()
    private let now = Date(timeIntervalSinceReferenceDate: 10_000)

    private func isDue(age: TimeInterval, activityAge: TimeInterval, _ trigger: ClaudeUsageRefreshPolicy.Trigger) -> Bool {
        policy.isDue(lastAttempt: now - age, lastActivity: now - activityAge, now: now, trigger: trigger)
    }

    @Test("due when never attempted")
    func neverAttempted() {
        #expect(policy.isDue(lastAttempt: nil, lastActivity: nil, now: now, trigger: .periodic))
    }

    @Test("the schedule reads once a minute while there is new activity")
    func periodic() {
        #expect(!isDue(age: 59, activityAge: 1, .periodic))
        #expect(isDue(age: 60, activityAge: 1, .periodic))
    }

    @Test("the schedule skips a reading without activity since the last one")
    func periodicWithoutActivity() {
        #expect(!isDue(age: 120, activityAge: 121, .periodic))
    }

    @Test("viewing waits half a minute, with or without activity")
    func viewing() {
        #expect(!isDue(age: 29, activityAge: 500, .viewing))
        #expect(isDue(age: 30, activityAge: 500, .viewing))
    }

    @Test("asking for a reading always takes one")
    func manual() {
        #expect(isDue(age: 0, activityAge: 500, .manual))
    }

    @Test("the next look is a minute after the last reading")
    func delay() {
        #expect(policy.delay(lastAttempt: now - 20, now: now) == 40)
        #expect(policy.delay(lastAttempt: now - 90, now: now) == 60)
        #expect(policy.delay(lastAttempt: nil, now: now) == 60)
    }

    @Test("in use for ten minutes after the last activity")
    func inUse() {
        #expect(policy.isInUse(lastActivity: now - 599, now: now))
        #expect(!policy.isInUse(lastActivity: now - 600, now: now))
        #expect(!policy.isInUse(lastActivity: nil, now: now))
    }
}

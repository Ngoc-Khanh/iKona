import IKonaDomain
import Foundation
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("ClaudeUsageFormat")
struct ClaudeUsageFormatTests {
    private let now = Date(timeIntervalSinceReferenceDate: 0)

    @Test("percentages are whole numbers within 0…100", arguments: [
        (0.0, 0), (0.426, 43), (1.0, 100), (1.4, 100),
    ])
    func percent(fraction: Double, expected: Int) {
        #expect(ClaudeUsageFormat.percent(fraction) == expected)
    }

    @Test("a reset later today shows the time, a later day also the weekday")
    func resetAhead() throws {
        var calendar = Calendar.current
        calendar.timeZone = .current
        let morning = calendar.startOfDay(for: now) + 3_600
        let today = try #require(ClaudeUsageFormat.resetText(morning + 3_600, now: morning))
        let later = try #require(ClaudeUsageFormat.resetText(morning + 3_600 + 172_800, now: morning))
        let weekday = (morning + 3_600 + 172_800).formatted(.dateTime.weekday(.abbreviated))
        #expect(!today.contains(weekday))
        #expect(later.contains(weekday))
    }

    @Test("a past or unknown reset shows nothing")
    func noReset() {
        #expect(ClaudeUsageFormat.resetText(nil, now: now) == nil)
        #expect(ClaudeUsageFormat.resetText(now, now: now) == nil)
    }

    @Test("the header names the plan when it is known")
    func header() {
        #expect(ClaudeUsageFormat.header(plan: "pro").contains("Pro"))
        #expect(!ClaudeUsageFormat.header(plan: nil).contains("·"))
    }

    @Test("the hover line says what is left and when it resets")
    func summary() {
        let limit = ClaudeUsageLimit(window: .session, used: 0.63, resetsAt: now + 3_600)
        let text = ClaudeUsageFormat.summary(limit, now: now)
        #expect(text.contains("37"))
        #expect(text.contains("·"))
        let undated = ClaudeUsageLimit(window: .session, used: 1.2, resetsAt: nil)
        #expect(ClaudeUsageFormat.summary(undated, now: now).contains("0"))
        #expect(!ClaudeUsageFormat.summary(undated, now: now).contains("·"))
    }

    @Test("each window has its own title")
    func titles() {
        let titles = [ClaudeUsageLimit.Window.session, .week, .modelWeek("Fable")].map(ClaudeUsageFormat.title)
        #expect(Set(titles).count == 3)
        #expect(titles[2].contains("Fable"))
    }

    @Test("each error has its own message")
    func messages() {
        let errors: [ClaudeUsageError] = [
            .commandNotFound, .notSignedIn, .noSubscriptionLimits, .timedOut, .unreadableOutput,
        ]
        #expect(Set(errors.map(ClaudeUsageFormat.message)).count == errors.count)
    }
}

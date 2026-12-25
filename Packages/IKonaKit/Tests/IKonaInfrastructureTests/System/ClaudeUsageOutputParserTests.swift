import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("ClaudeUsageOutputParser")
struct ClaudeUsageOutputParserTests {
    private let parser = ClaudeUsageOutputParser()

    private func date(_ text: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: text))
    }

    /// 2026-12-14 03:00 in Saigon.
    private func now() throws -> Date { try date("2026-12-13T20:00:00Z") }

    @Test("reads the session, week and model limits")
    func readsLimits() throws {
        let output = """
            You are currently using your subscription to power your Claude Code usage

            Estimated cost: $0.00
            Current session: 14% used · 49m of 5h · resets Dec 14 at 5:40am (Asia/Saigon)
            Current week (all models): 25% used · day 6 of 7 · resets Dec 15 at 10am (Asia/Saigon)
            Current week (Fable): 3% used

            What's contributing to your usage?
            """
        let expected = [
            ClaudeUsageLimit(window: .session, used: 0.14, resetsAt: try date("2026-12-13T22:40:00Z")),
            ClaudeUsageLimit(window: .week, used: 0.25, resetsAt: try date("2026-12-15T03:00:00Z")),
            ClaudeUsageLimit(window: .modelWeek("Fable"), used: 0.03, resetsAt: nil),
        ]
        #expect(try parser.report(from: output, now: now()) == .limits(expected))
    }

    @Test("a reset in January read in December belongs to next year")
    func nextYear() throws {
        let output = "Current week (all models): 5% used · resets Jan 2 at 12pm (UTC)"
        let report = try parser.report(from: output, now: date("2026-12-30T00:00:00Z"))
        guard case .limits(let limits) = report else { Issue.record("Expected subscription limits"); return }
        #expect(limits.first?.resetsAt == (try date("2027-01-02T12:00:00Z")))
    }

    @Test("an unreadable reset keeps the percentage")
    func unreadableReset() throws {
        let limits = try parser.report(from: "Current session: 7% used · resets soon", now: now())
        #expect(limits == .limits([ClaudeUsageLimit(window: .session, used: 0.07, resetsAt: nil)]))
    }

    @Test("a cost-only report is a successful reading", arguments: ["Estimated cost: $0.00", "Total cost: $1.23"])
    func costOnly(report: String) throws {
        #expect(try parser.report(from: report, now: now()) == .costOnly)
    }

    @Test("output without limits says why", arguments: [
        ("Not logged in · Please run /login", ClaudeUsageError.notSignedIn),
        ("something else", .unreadableOutput),
        ("", .unreadableOutput),
    ])
    func failures(output: String, expected: ClaudeUsageError) throws {
        let now = try now()
        #expect(throws: expected) { try parser.report(from: output, now: now) }
    }

    @Test("only the plan name is read from the sign-in status", arguments: [
        (#"{"loggedIn": true, "email": "a@b.c", "subscriptionType": "pro"}"#, "pro"),
        (#"{"loggedIn": false}"#, nil),
        ("Not logged in", nil),
    ])
    func plan(output: String, expected: String?) {
        #expect(parser.plan(from: output) == expected)
    }
}

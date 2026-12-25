import Foundation
import IKonaDomain

/// Reads the limit lines of `claude -p "/usage"`. The text is meant for people, so anything that does
/// not match is ignored.
nonisolated struct ClaudeUsageOutputParser: Sendable {
    func report(from output: String, now: Date) throws -> ClaudeUsage.Report {
        let limits = output.split(separator: "\n").compactMap { limit(from: String($0), now: now) }
        guard limits.isEmpty else { return .limits(limits) }
        if output.contains("Not logged in") || output.contains("/login") { throw ClaudeUsageError.notSignedIn }
        let costLine = /^\s*(?:Estimated cost|Total cost):\s*\$[0-9]/
        if output.split(separator: "\n").contains(where: { $0.firstMatch(of: costLine) != nil }) { return .costOnly }
        throw ClaudeUsageError.unreadableOutput
    }

    /// The plan in the JSON of `claude auth status`. The status also names the account; nothing else of
    /// it is read.
    func plan(from output: String) -> String? {
        struct Status: Decodable {
            let subscriptionType: String?
        }
        return try? JSONDecoder().decode(Status.self, from: Data(output.utf8)).subscriptionType
    }

    private func limit(from line: String, now: Date) -> ClaudeUsageLimit? {
        let pattern = /^Current (?:(session)|week \(([^)]*)\)): (\d+(?:\.\d+)?)% used/
        guard let match = line.firstMatch(of: pattern), let percent = Double(match.3) else { return nil }
        let window: ClaudeUsageLimit.Window
        if match.1 != nil {
            window = .session
        } else if let name = match.2 {
            window = name == "all models" ? .week : .modelWeek(String(name))
        } else {
            return nil
        }
        return ClaudeUsageLimit(window: window, used: percent / 100, resetsAt: resetDate(in: line, now: now))
    }

    /// "resets Dec 14 at 5:40am (Asia/Saigon)"; the year is the nearest one that is not past.
    private func resetDate(in line: String, now: Date) -> Date? {
        let pattern = /resets ([A-Z][a-z]{2}) (\d{1,2}) at (\d{1,2})(?::(\d{2}))?(am|pm) \(([^)]+)\)/
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        guard let match = line.firstMatch(of: pattern),
              let month = months.firstIndex(of: String(match.1)),
              let day = Int(match.2), let hour = Int(match.3),
              let timeZone = TimeZone(identifier: String(match.6)) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var components = DateComponents()
        components.month = month + 1
        components.day = day
        components.hour = hour % 12 + (match.5 == "pm" ? 12 : 0)
        components.minute = match.4.flatMap { Int($0) } ?? 0
        let year = calendar.component(.year, from: now)
        let yesterday = now.addingTimeInterval(-86_400)
        for candidate in [year, year + 1] {
            components.year = candidate
            if let date = calendar.date(from: components), date > yesterday { return date }
        }
        return nil
    }
}

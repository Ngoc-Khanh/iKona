import IKonaDomain
import IKonaApplication
import Foundation

/// The texts of Claude Usage.
enum ClaudeUsageFormat {
    static func percent(_ fraction: Double) -> Int {
        Int((min(max(fraction, 0), 1) * 100).rounded())
    }

    static func percentText(_ fraction: Double) -> String {
        String(localized: "\(percent(fraction))%", bundle: .module)
    }

    /// "Plan usage limits · Pro", without the plan when it is unknown.
    static func header(plan: String?) -> String {
        guard let plan else { return String(localized: "Plan usage limits", bundle: .module) }
        return String(localized: "Plan usage limits · \(plan.capitalized)", bundle: .module)
    }

    static func title(_ window: ClaudeUsageLimit.Window) -> String {
        switch window {
        case .session: String(localized: "5-hour limit", bundle: .module)
        case .week: String(localized: "Weekly · all models", bundle: .module)
        case .modelWeek(let name): String(localized: "Weekly · \(name)", bundle: .module)
        }
    }

    /// "Resets at 5:40 AM" today, "Resets Tue 10:00 AM" later; `nil` when unknown or past.
    static func resetText(_ date: Date?, now: Date) -> String? {
        guard let date, date > now else { return nil }
        if Calendar.current.isDate(date, inSameDayAs: now) {
            let time = date.formatted(date: .omitted, time: .shortened)
            return String(localized: "Resets at \(time)", bundle: .module)
        }
        let time = date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
        return String(localized: "Resets \(time)", bundle: .module)
    }

    /// "37% left · Resets at 5:40 AM", without the reset when it is unknown.
    static func summary(_ limit: ClaudeUsageLimit, now: Date) -> String {
        let left = percentText(max(1 - limit.used, 0))
        let remaining = String(localized: "\(left) left", bundle: .module)
        guard let reset = resetText(limit.resetsAt, now: now) else { return remaining }
        return "\(remaining) · \(reset)"
    }

    static func readAtText(_ date: Date) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        return String(localized: "Updated \(time)", bundle: .module)
    }

    static func message(_ error: ClaudeUsageError) -> String {
        switch error {
        case .commandNotFound:
            String(localized: "Claude Code was not found.", bundle: .module)
        case .notSignedIn:
            String(localized: "Sign in to Claude Code to see your limits.", bundle: .module)
        case .noSubscriptionLimits:
            String(localized: "This account has no subscription limits.", bundle: .module)
        case .timedOut:
            String(localized: "Claude Code did not answer in time.", bundle: .module)
        case .unreadableOutput:
            String(localized: "Could not read the usage. Claude Code may have changed.", bundle: .module)
        }
    }
}

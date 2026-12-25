import Foundation

/// How Settings writes a duration, the same in every pane: "1.5 s".
nonisolated enum SettingsDurationText {
    static func text(_ seconds: Double) -> String {
        String(localized: "\(number(seconds)) s", bundle: .module)
    }

    static func number(_ seconds: Double, locale: Locale = .current) -> String {
        seconds.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }
}

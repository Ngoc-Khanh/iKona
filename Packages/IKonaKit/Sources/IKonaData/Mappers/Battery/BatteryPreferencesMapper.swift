import Foundation
import IKonaDomain

struct BatteryPreferencesMapper {
    private enum Key {
        static let enabled = "isEnabled"
        static let duration = "displayDuration"
        static let warns = "warnsOnLowBattery"
        static let threshold = "lowBatteryThreshold"
        static let sound = "playsSoundOnLowBattery"
        static let lowPowerMode = "notifiesOnLowPowerMode"
        static let hiddenLabel = "hidesLabel"
        static let hiddenPercentage = "hidesPercentage"
    }

    func dictionary(from preferences: BatteryPreferences) -> [String: Any] {
        [
            Key.enabled: preferences.isEnabled,
            Key.duration: preferences.displayDuration.secondsDouble,
            Key.warns: preferences.warnsOnLowBattery,
            Key.threshold: preferences.lowBatteryThreshold,
            Key.sound: preferences.playsSoundOnLowBattery,
            Key.lowPowerMode: preferences.notifiesOnLowPowerMode,
            Key.hiddenLabel: preferences.hidesLabel,
            Key.hiddenPercentage: preferences.hidesPercentage,
        ]
    }

    /// Reads stored preferences; missing or mistyped values fall back to the defaults and the initializer
    /// clamps out-of-range ones.
    func preferences(from dictionary: [String: Any]?) -> BatteryPreferences {
        let fallback = BatteryPreferences.default
        let storedSeconds = dictionary?[Key.duration] as? Double
        let seconds = storedSeconds.flatMap { $0.isFinite ? min(max($0, 0), 3_600) : nil }
            ?? fallback.displayDuration.secondsDouble
        return BatteryPreferences(
            isEnabled: dictionary?[Key.enabled] as? Bool ?? fallback.isEnabled,
            displayDuration: .milliseconds(Int64((seconds * 1_000).rounded())),
            warnsOnLowBattery: dictionary?[Key.warns] as? Bool ?? fallback.warnsOnLowBattery,
            lowBatteryThreshold: dictionary?[Key.threshold] as? Int ?? fallback.lowBatteryThreshold,
            playsSoundOnLowBattery: dictionary?[Key.sound] as? Bool ?? fallback.playsSoundOnLowBattery,
            notifiesOnLowPowerMode: dictionary?[Key.lowPowerMode] as? Bool ?? fallback.notifiesOnLowPowerMode,
            hidesLabel: dictionary?[Key.hiddenLabel] as? Bool ?? fallback.hidesLabel,
            hidesPercentage: dictionary?[Key.hiddenPercentage] as? Bool ?? fallback.hidesPercentage
        )
    }
}

private extension Duration {
    var secondsDouble: Double {
        let components = components
        return Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}

import Foundation
import IKonaDomain

/// Text for the battery notice.
enum BatteryFormat {
    /// What the battery is doing, for the card's main line.
    static func detail(_ status: BatteryStatus, locale: Locale = .current) -> String {
        if status.isOnPowerAdapter, status.isCharged {
            return String(localized: "Fully charged", bundle: .module)
        }
        // macOS can report this for up to a minute after the charger goes in, which is when the card is up, so
        // it names what did happen. The Monitor island still says "Not charging".
        if status.isOnPowerAdapter, !status.isCharging {
            return String(localized: "Power connected", bundle: .module)
        }
        guard let time = status.timeRemaining else {
            return String(localized: "Calculating…", bundle: .module)
        }
        let duration = time.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
        return status.isCharging
            ? String(localized: "\(duration) until full", bundle: .module)
            : String(localized: "\(duration) remaining", bundle: .module)
    }

    /// The compact notice's "2h 39m"; empty without an estimate.
    static func compactTimeToFull(_ status: BatteryStatus, locale: Locale = .current) -> String {
        status.timeToFull?.formatted(.units(allowed: [.hours, .minutes], width: .narrow).locale(locale)) ?? ""
    }

    static func title(_ kind: BatteryNoticeKind, _ status: BatteryStatus) -> String {
        // Two keys: Vietnamese words a low battery differently.
        kind == .lowBattery
            ? String(localized: "battery.card.lowTitle", defaultValue: "\(status.percentage)% Battery", bundle: .module)
            : String(localized: "battery.card.title", defaultValue: "\(status.percentage)% Battery", bundle: .module)
    }

    static func subtitle(_ kind: BatteryNoticeKind, _ status: BatteryStatus, locale: Locale = .current) -> String {
        switch kind {
        case .lowBattery: String(localized: "Click to open Battery settings", bundle: .module)
        case .charging, .timeToFull: detail(status, locale: locale)
        case .lowPowerMode: String(localized: "Low Power Mode enabled", bundle: .module)
        }
    }

    /// What VoiceOver adds after the sentence: only the charging notices' line says more than it.
    static func spokenValue(_ kind: BatteryNoticeKind, _ status: BatteryStatus, locale: Locale = .current) -> String {
        kind.isCharging ? detail(status, locale: locale) : ""
    }

    /// The whole card for VoiceOver.
    static func spoken(_ kind: BatteryNoticeKind, _ status: BatteryStatus) -> String {
        switch kind {
        case .lowBattery: String(localized: "Low battery, \(status.percentage) percent", bundle: .module)
        case .charging, .timeToFull: String(localized: "Charging, \(status.percentage) percent", bundle: .module)
        case .lowPowerMode: String(localized: "Low Power Mode, \(status.percentage) percent", bundle: .module)
        }
    }
}

import Foundation
import IKonaDomain

/// Text for the battery notice.
enum BatteryFormat {
    static func percentText(_ status: BatteryStatus) -> String {
        String(localized: "\(status.percentage)%", bundle: .module)
    }

    /// What the battery is doing, for the card's main line.
    static func detail(_ status: BatteryStatus, locale: Locale = .current) -> String {
        if status.isOnPowerAdapter, status.isCharged {
            return String(localized: "Fully charged", bundle: .module)
        }
        if status.isOnPowerAdapter, !status.isCharging {
            return String(localized: "Not charging", bundle: .module)
        }
        guard let time = status.timeRemaining else {
            return String(localized: "Calculating…", bundle: .module)
        }
        let duration = time.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
        return status.isCharging
            ? String(localized: "\(duration) until full", bundle: .module)
            : String(localized: "\(duration) remaining", bundle: .module)
    }
}

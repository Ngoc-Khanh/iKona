import Foundation
import IKonaDomain
import IOKit.ps

/// Turns IOKit power source descriptions into the internal battery's status.
nonisolated struct PowerSourceDescriptionParser: Sendable {
    func status(from descriptions: [[String: Any]], isLowPowerModeEnabled: Bool) -> BatteryStatus? {
        guard let battery = descriptions.first(where: { $0[kIOPSTypeKey] as? String == kIOPSInternalBatteryType }),
              let capacity = battery[kIOPSCurrentCapacityKey] as? Int,
              let maximum = battery[kIOPSMaxCapacityKey] as? Int,
              maximum > 0 else { return nil }
        let isOnPowerAdapter = battery[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
        let isCharging = battery[kIOPSIsChargingKey] as? Bool ?? false
        // macOS reports -1 while estimating and 0 when the time does not apply.
        let minutes = battery[isCharging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int
        let timeApplies = isCharging || !isOnPowerAdapter
        let timeRemaining: Duration? = if timeApplies, let minutes, minutes > 0 { .seconds(minutes * 60) } else { nil }
        return BatteryStatus(
            level: Double(capacity) / Double(maximum),
            isOnPowerAdapter: isOnPowerAdapter,
            isCharging: isCharging,
            isCharged: battery[kIOPSIsChargedKey] as? Bool ?? false,
            timeRemaining: timeRemaining,
            isLowPowerModeEnabled: isLowPowerModeEnabled
        )
    }
}

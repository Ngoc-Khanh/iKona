/// Decides which battery notice, if any, a new status brings. Notices come from transitions only: the
/// first status is the baseline. The low battery notice fires once per crossing of the threshold; the
/// latch re-arms above the threshold and on the power adapter.
public enum BatteryNoticeDetector {
    public struct Outcome: Sendable, Equatable {
        public let notice: BatteryNoticeKind?
        /// Whether the battery is at or under the threshold on battery power, so the warning for this
        /// crossing has been given (or skipped at the baseline). Pass it back with the next status.
        public let hasPassedThreshold: Bool

        public init(notice: BatteryNoticeKind?, hasPassedThreshold: Bool) {
            self.notice = notice
            self.hasPassedThreshold = hasPassedThreshold
        }
    }

    public static func evaluate(
        previous: BatteryStatus?,
        current: BatteryStatus,
        preferences: BatteryPreferences,
        hasPassedThreshold: Bool
    ) -> Outcome {
        let isLow = !current.isOnPowerAdapter && current.percentage <= preferences.lowBatteryThreshold
        guard let previous, preferences.isEnabled else {
            return Outcome(notice: nil, hasPassedThreshold: isLow)
        }
        let notice: BatteryNoticeKind?
        if isLow, !hasPassedThreshold, preferences.warnsOnLowBattery {
            notice = .lowBattery
        } else if current.isOnPowerAdapter, !previous.isOnPowerAdapter {
            notice = .charging
        } else if current.isLowPowerModeEnabled, !previous.isLowPowerModeEnabled, preferences.notifiesOnLowPowerMode {
            notice = .lowPowerMode
        } else {
            notice = nil
        }
        return Outcome(notice: notice, hasPassedThreshold: isLow)
    }
}

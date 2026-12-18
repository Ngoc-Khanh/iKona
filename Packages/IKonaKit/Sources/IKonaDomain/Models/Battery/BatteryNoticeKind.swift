/// Why the island shows a battery notice.
public enum BatteryNoticeKind: String, Sendable, Equatable, CaseIterable {
    case charging
    case lowBattery
    case lowPowerMode
}

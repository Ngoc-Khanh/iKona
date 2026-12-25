/// Why the island shows a battery notice.
public enum BatteryNoticeKind: String, Sendable, Equatable, CaseIterable {
    case charging
    /// The time to full, for when macOS has it only after the charging card has gone.
    case timeToFull
    case lowBattery
    case lowPowerMode
}

import Foundation

public struct BatteryPreferences: Sendable, Equatable {
    public var isEnabled: Bool
    public var displayDuration: Duration
    public var warnsOnLowBattery: Bool
    /// Percentage at or below which the low battery notice fires.
    public var lowBatteryThreshold: Int
    public var playsSoundOnLowBattery: Bool
    public var notifiesOnLowPowerMode: Bool
    public var hidesLabel: Bool
    public var hidesPercentage: Bool

    public static let `default` = Self(
        isEnabled: true,
        displayDuration: .seconds(2),
        warnsOnLowBattery: true,
        lowBatteryThreshold: 20,
        playsSoundOnLowBattery: true,
        notifiesOnLowPowerMode: true,
        hidesLabel: false,
        hidesPercentage: false
    )
    public static let durationRange: ClosedRange<Duration> = .milliseconds(500)...(.seconds(5))
    public static let thresholdRange: ClosedRange<Int> = 5...50

    public init(
        isEnabled: Bool,
        displayDuration: Duration,
        warnsOnLowBattery: Bool,
        lowBatteryThreshold: Int,
        playsSoundOnLowBattery: Bool,
        notifiesOnLowPowerMode: Bool,
        hidesLabel: Bool,
        hidesPercentage: Bool
    ) {
        self.isEnabled = isEnabled
        self.displayDuration = min(max(displayDuration, Self.durationRange.lowerBound), Self.durationRange.upperBound)
        self.warnsOnLowBattery = warnsOnLowBattery
        self.lowBatteryThreshold = min(max(lowBatteryThreshold, Self.thresholdRange.lowerBound), Self.thresholdRange.upperBound)
        self.playsSoundOnLowBattery = playsSoundOnLowBattery
        self.notifiesOnLowPowerMode = notifiesOnLowPowerMode
        self.hidesLabel = hidesLabel
        self.hidesPercentage = hidesPercentage
    }
}

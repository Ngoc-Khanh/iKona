import Foundation

/// The Mac's internal battery as macOS last reported it.
public struct BatteryStatus: Sendable, Equatable {
    /// Charge from 0 to 1.
    public var level: Double
    public var isOnPowerAdapter: Bool
    public var isCharging: Bool
    public var isCharged: Bool
    /// Time to empty on battery or to full while charging; `nil` while macOS is still estimating or when
    /// neither applies (on the adapter without charging).
    public var timeRemaining: Duration?
    public var isLowPowerModeEnabled: Bool

    public init(
        level: Double,
        isOnPowerAdapter: Bool,
        isCharging: Bool = false,
        isCharged: Bool = false,
        timeRemaining: Duration? = nil,
        isLowPowerModeEnabled: Bool = false
    ) {
        self.level = Self.clampedLevel(level)
        self.isOnPowerAdapter = isOnPowerAdapter
        self.isCharging = isCharging
        self.isCharged = isCharged
        self.timeRemaining = timeRemaining
        self.isLowPowerModeEnabled = isLowPowerModeEnabled
    }

    /// The time left to a full charge; `nil` unless charging with an estimate.
    public var timeToFull: Duration? { isOnPowerAdapter && isCharging && !isCharged ? timeRemaining : nil }

    /// The level as a whole percentage, the way macOS shows it.
    public var percentage: Int { Int((Self.clampedLevel(level) * 100).rounded()) }

    private static func clampedLevel(_ level: Double) -> Double {
        level.isFinite ? min(max(level, 0), 1) : 0
    }
}

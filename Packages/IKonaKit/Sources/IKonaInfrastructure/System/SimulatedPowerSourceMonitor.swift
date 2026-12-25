#if DEBUG
import Foundation
import IKonaDomain

/// Stands in for the real battery while designing the notices: plugs in, runs low and turns on Low Power
/// Mode in turn, one step every `interval`, so each notice can be watched and measured without touching
/// the charger. Debug builds only; the Composition Root picks it on request.
nonisolated public struct SimulatedPowerSourceMonitor: PowerSourceMonitor {
    /// Baseline, plugged in before macOS has a time to full, then with it, unplugged above the threshold, low
    /// battery, Low Power Mode, back to normal.
    public static let script: [BatteryStatus] = [
        BatteryStatus(level: 0.5, isOnPowerAdapter: false, timeRemaining: .seconds(4 * 3_600)),
        BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true),
        BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true, timeRemaining: .seconds(95 * 60)),
        BatteryStatus(level: 0.21, isOnPowerAdapter: false),
        BatteryStatus(level: 0.2, isOnPowerAdapter: false, timeRemaining: .seconds(40 * 60)),
        BatteryStatus(level: 0.2, isOnPowerAdapter: false, timeRemaining: .seconds(55 * 60), isLowPowerModeEnabled: true),
        BatteryStatus(level: 0.5, isOnPowerAdapter: false, timeRemaining: .seconds(4 * 3_600)),
    ]

    private let timeProvider: any TimeProvider
    private let interval: Duration

    public init(timeProvider: any TimeProvider, interval: Duration = .seconds(6)) {
        self.timeProvider = timeProvider
        self.interval = interval
    }

    public func statusChanges() async -> AsyncStream<BatteryStatus> {
        let (stream, continuation) = AsyncStream.makeStream(of: BatteryStatus.self)
        let timeProvider = timeProvider, interval = interval
        let task = Task {
            var index = 0
            while !Task.isCancelled {
                continuation.yield(Self.script[index % Self.script.count])
                index += 1
                do { try await timeProvider.sleep(for: interval) } catch { break }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return stream
    }
}
#endif

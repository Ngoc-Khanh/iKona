import Foundation
import IKonaDomain

/// `TimeProvider` backed by the system clock.
///
/// `nonisolated` because this target defaults to the main actor, while time is needed from any
/// isolation domain.
public nonisolated struct SystemTimeProvider: TimeProvider {
    public init() {}

    public var now: Date {
        Date()
    }

    /// Sleeps with an explicit tolerance. With none, the system may coalesce the wakeup by several
    /// percent of the duration (measured: 7.5 s late on a 120 s sleep), so a long countdown would end
    /// minutes late.
    public func sleep(for duration: Duration) async throws {
        try await Task.sleep(for: duration, tolerance: Self.tolerance(for: duration))
    }

    /// A tenth of `duration`, at most 100 ms: room for the system to coalesce wakeups, never a
    /// noticeable delay.
    public static func tolerance(for duration: Duration) -> Duration {
        min(duration / 10, maximumTolerance)
    }

    private static let maximumTolerance = Duration.milliseconds(100)
}

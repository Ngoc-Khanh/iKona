import Foundation

/// The current time and the ability to wait.
///
/// Domain and Application code never call `Date()` or `Task.sleep` directly; they ask a
/// `TimeProvider`, so tests can control time.
public protocol TimeProvider: Sendable {
    /// The current point in time.
    var now: Date { get }

    /// Suspends the current task for `duration`.
    ///
    /// - Throws: `CancellationError` when the task is cancelled while waiting.
    func sleep(for duration: Duration) async throws
}

import Foundation
import IKonaDomain
import Synchronization

/// `sleep` never returns on its own: it waits until its task is cancelled. The first `immediateSleeps`
/// calls return at once instead. `sleepStarted` yields each time a sleep begins; `sleepCancelled` each
/// time one is cancelled.
public final class StubBlockingTimeProvider: TimeProvider {
    public let now = Date(timeIntervalSinceReferenceDate: 0)
    public let sleepStarted: AsyncStream<Void>
    public let sleepCancelled: AsyncStream<Void>
    private let sleepStartedContinuation: AsyncStream<Void>.Continuation
    private let sleepCancelledContinuation: AsyncStream<Void>.Continuation
    private let immediateSleeps: Mutex<Int>

    public init(immediateSleeps: Int = 0) {
        (sleepStarted, sleepStartedContinuation) = AsyncStream.makeStream(of: Void.self)
        (sleepCancelled, sleepCancelledContinuation) = AsyncStream.makeStream(of: Void.self)
        self.immediateSleeps = Mutex(immediateSleeps)
    }

    public func sleep(for duration: Duration) async throws {
        sleepStartedContinuation.yield()
        let returnsAtOnce = immediateSleeps.withLock { remaining in
            defer { remaining = max(remaining - 1, 0) }
            return remaining > 0
        }
        guard !returnsAtOnce else { return }
        do {
            try await Task.sleep(for: .seconds(3_600))
        } catch {
            sleepCancelledContinuation.yield()
            throw error
        }
    }
}

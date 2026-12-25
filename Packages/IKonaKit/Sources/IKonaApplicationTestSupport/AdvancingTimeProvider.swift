import Foundation
import IKonaDomain
import Synchronization

/// `sleep` moves `now` forward and returns at once, `limit` times; after that it waits for cancellation.
public final class AdvancingTimeProvider: TimeProvider {
    private struct State {
        var now = Date(timeIntervalSinceReferenceDate: 0)
        var sleeps: [Duration] = []
        var limit: Int
    }

    private let state: Mutex<State>

    public init(limit: Int = 0) {
        state = Mutex(State(limit: limit))
    }

    public var now: Date { state.withLock { $0.now } }
    public var requestedSleeps: [Duration] { state.withLock { $0.sleeps } }

    public func advance(by seconds: TimeInterval) {
        state.withLock { $0.now += seconds }
    }

    public func sleep(for duration: Duration) async throws {
        let returnsAtOnce = state.withLock { state in
            state.sleeps.append(duration)
            guard state.limit > 0 else { return false }
            state.limit -= 1
            state.now += TimeInterval(duration.components.seconds)
            return true
        }
        guard !returnsAtOnce else { return }
        try await Task.sleep(for: .seconds(3_600))
    }
}

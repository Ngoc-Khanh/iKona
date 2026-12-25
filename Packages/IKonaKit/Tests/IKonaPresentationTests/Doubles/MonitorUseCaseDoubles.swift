import IKonaApplication
import IKonaDomain

@MainActor
final class StubObserveMonitorReadingsUseCase: ObserveMonitorReadingsUseCase {
    private(set) var subscriptions = 0
    private let updates = AsyncStream<MonitorSessionUpdate>.makeStream(bufferingPolicy: .bufferingNewest(1))

    func execute(_ command: Void) async throws -> AsyncStream<MonitorSessionUpdate> {
        subscriptions += 1
        return updates.stream
    }

    @discardableResult
    func send(_ update: MonitorSessionUpdate) -> AsyncStream<MonitorSessionUpdate>.Continuation.YieldResult {
        updates.continuation.yield(update)
    }
}

actor SpyOpenMonitorUseCase: OpenMonitorUseCase {
    private(set) var calls = 0
    private(set) var successes = 0
    private var holdNext = false
    private var failNext = false
    private var gate: CheckedContinuation<Void, Never>?

    func pauseNext() { holdNext = true }
    func rejectNext() { failNext = true }
    func resume() {
        gate?.resume()
        gate = nil
    }

    func execute(_ command: Void) async throws {
        calls += 1
        if holdNext {
            holdNext = false
            await withCheckedContinuation { gate = $0 }
        }
        if failNext {
            failNext = false
            throw TestError.rejected
        }
        successes += 1
    }

    private enum TestError: Error { case rejected }
}

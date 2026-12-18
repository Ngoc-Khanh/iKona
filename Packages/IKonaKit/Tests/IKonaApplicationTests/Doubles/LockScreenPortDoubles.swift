import Foundation
import IKonaApplication
import IKonaDomain
import Synchronization

actor FakeScreenLockSource: ScreenLockSource {
    private let initial: ScreenLockState
    private var continuations: [AsyncStream<ScreenLockState>.Continuation] = []
    private(set) var subscriptions = 0

    init(initial: ScreenLockState = .unlocked) { self.initial = initial }

    func lockStates() -> AsyncStream<ScreenLockState> {
        subscriptions += 1
        let (stream, continuation) = AsyncStream.makeStream(of: ScreenLockState.self)
        continuations.append(continuation)
        continuation.yield(initial)
        return stream
    }

    func send(_ state: ScreenLockState) { continuations.forEach { $0.yield(state) } }
}

actor SpyIslandLockScreenPresenter: IslandLockScreenPresenter {
    private let isAvailable: Bool
    private(set) var calls: [Call] = []

    enum Call: Equatable { case show, remove }

    init(isAvailable: Bool = true) { self.isAvailable = isAvailable }

    func showOnLockScreen() -> Bool {
        calls.append(.show)
        return isAvailable
    }

    func removeFromLockScreen() { calls.append(.remove) }
}

actor FakeLockScreenPreferencesRepository: LockScreenPreferencesRepository {
    private var value: LockScreenPreferences
    private var continuations: [AsyncStream<LockScreenPreferences>.Continuation] = []

    init(_ value: LockScreenPreferences = .default) { self.value = value }

    func load() -> LockScreenPreferences { value }

    func save(_ value: LockScreenPreferences) {
        self.value = value
        continuations.forEach { $0.yield(value) }
    }

    func changes() -> AsyncStream<LockScreenPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: LockScreenPreferences.self)
        continuations.append(continuation)
        continuation.yield(value)
        return stream
    }
}

/// Records each sleep and holds it until `finishSleep()` or cancellation.
final class FakeLockScreenTimeProvider: TimeProvider, @unchecked Sendable {
    private let state = Mutex((sleeps: [Duration](), continuations: [CheckedContinuation<Void, Error>]()))

    var now: Date { Date(timeIntervalSinceReferenceDate: 10) }
    var sleeps: [Duration] { state.withLock { $0.sleeps } }

    func sleep(for duration: Duration) async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                state.withLock { $0.sleeps.append(duration); $0.continuations.append(continuation) }
            }
        } onCancel: {
            let continuation = state.withLock { $0.continuations.isEmpty ? nil : $0.continuations.removeFirst() }
            continuation?.resume(throwing: CancellationError())
        }
    }

    func finishSleep() {
        let continuation = state.withLock { $0.continuations.isEmpty ? nil : $0.continuations.removeFirst() }
        continuation?.resume()
    }
}

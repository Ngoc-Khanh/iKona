import IKonaApplication
import IKonaDomain

final class StubObserveScreenLockUseCase: ObserveScreenLockUseCase {
    private let stream: AsyncStream<LockIndicatorState>
    private let continuation: AsyncStream<LockIndicatorState>.Continuation

    init() { (stream, continuation) = AsyncStream.makeStream(of: LockIndicatorState.self) }

    func execute(_ command: Void) async throws -> ObserveScreenLockResult { ObserveScreenLockResult(states: stream) }

    func send(_ value: LockIndicatorState) { continuation.yield(value) }
}

final class StubObserveLockScreenPreferencesUseCase: ObserveLockScreenPreferencesUseCase {
    private let stream: AsyncStream<LockScreenPreferences>
    private let continuation: AsyncStream<LockScreenPreferences>.Continuation

    init() { (stream, continuation) = AsyncStream.makeStream(of: LockScreenPreferences.self) }

    func execute(_ command: Void) async throws -> ObserveLockScreenPreferencesResult {
        ObserveLockScreenPreferencesResult(preferences: stream)
    }

    func send(_ value: LockScreenPreferences) { continuation.yield(value) }
}

actor SpyUpdateLockScreenPreferencesUseCase: UpdateLockScreenPreferencesUseCase {
    private(set) var values: [LockScreenPreferences] = []
    private var failsNext = false

    func failNext() { failsNext = true }

    func execute(_ command: UpdateLockScreenPreferencesCommand) async throws {
        if failsNext {
            failsNext = false
            throw CancellationError()
        }
        values.append(command.preferences)
    }
}

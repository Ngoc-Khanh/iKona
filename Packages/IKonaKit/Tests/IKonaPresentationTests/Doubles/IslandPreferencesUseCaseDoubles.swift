import IKonaApplication
import IKonaDomain

/// Serves one stream of preferences the test feeds with `send(_:)`.
final class StubObserveIslandPreferencesUseCase: ObserveIslandPreferencesUseCase {
    private let stream: AsyncStream<IslandPreferences>
    private let continuation: AsyncStream<IslandPreferences>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: IslandPreferences.self)
    }

    func execute(_ command: Void) async throws -> ObserveIslandPreferencesResult {
        ObserveIslandPreferencesResult(preferences: stream)
    }

    func send(_ preferences: IslandPreferences) {
        continuation.yield(preferences)
    }
}

actor SpyUpdateIslandPreferencesUseCase: UpdateIslandPreferencesUseCase {
    private(set) var updates: [IslandPreferences] = []

    private var shouldFail = false

    private var onSuccess: (@Sendable () async throws -> Void)?

    func beforeReturningSuccess(_ action: @escaping @Sendable () async throws -> Void) {
        onSuccess = action
    }

    func failUpdates() {
        shouldFail = true
    }

    func execute(_ command: UpdateIslandPreferencesCommand) async throws {
        updates.append(command.preferences)
        if shouldFail { throw IslandPreferencesError.hoverDelayOutOfRange }
        try await onSuccess?()
    }
}

/// Serves one stream of displays the test feeds with `send(_:)`.
final class StubObserveConnectedDisplaysUseCase: ObserveConnectedDisplaysUseCase {
    private let stream: AsyncStream<[ConnectedDisplay]>
    private let continuation: AsyncStream<[ConnectedDisplay]>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: [ConnectedDisplay].self)
    }

    func execute(_ command: Void) async throws -> ObserveConnectedDisplaysResult {
        ObserveConnectedDisplaysResult(displays: stream)
    }

    func send(_ displays: [ConnectedDisplay]) {
        continuation.yield(displays)
    }
}

import Foundation
import IKonaDomain
import Synchronization

/// A level source the test feeds with `send(_:)`; records the tapped bundle IDs and whether its
/// consumer has gone.
final class FakeAudioLevelSource: AudioLevelSource {
    private struct State {
        var bundleIDs: [String] = []
        var isTerminated = false
    }

    private let state = Mutex(State())
    private let stream: AsyncStream<AudioLevels?>
    private let continuation: AsyncStream<AudioLevels?>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: AudioLevels?.self)
        continuation.onTermination = { [weak self] _ in self?.state.withLock { $0.isTerminated = true } }
    }

    var bundleIDs: [String] { state.withLock { $0.bundleIDs } }
    var isTerminated: Bool { state.withLock { $0.isTerminated } }

    func levelChanges(of bundleID: String) async -> AsyncStream<AudioLevels?> {
        state.withLock { $0.bundleIDs.append(bundleID) }
        return stream
    }

    func send(_ levels: AudioLevels?) {
        continuation.yield(levels)
    }

    func finish() {
        continuation.finish()
    }
}

/// A clock the test moves by hand.
final class ManualTimeProvider: TimeProvider {
    private let date = Mutex(Date(timeIntervalSinceReferenceDate: 0))

    var now: Date { date.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        date.withLock { $0 += seconds }
    }

    func sleep(for duration: Duration) async throws {}
}

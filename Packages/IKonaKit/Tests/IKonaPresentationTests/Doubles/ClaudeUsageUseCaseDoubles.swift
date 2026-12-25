import IKonaDomain
import IKonaApplication
import Synchronization

/// Serves one stream of usage snapshots the test feeds with `send(_:)`.
final class StubObserveClaudeUsageUseCase: ObserveClaudeUsageUseCase {
    private let stream: AsyncStream<ClaudeUsageSnapshot>
    private let continuation: AsyncStream<ClaudeUsageSnapshot>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: ClaudeUsageSnapshot.self)
    }

    func execute(_ command: Void) async throws -> ObserveClaudeUsageResult {
        ObserveClaudeUsageResult(snapshots: stream)
    }

    func send(_ snapshot: ClaudeUsageSnapshot) {
        continuation.yield(snapshot)
    }
}

final class SpyRefreshClaudeUsageUseCase: RefreshClaudeUsageUseCase {
    private let state = Mutex<[ClaudeUsageRefreshPolicy.Trigger]>([])

    var triggers: [ClaudeUsageRefreshPolicy.Trigger] {
        state.withLock { $0 }
    }

    func execute(_ command: RefreshClaudeUsageCommand) async throws {
        state.withLock { $0.append(command.trigger) }
    }
}

final class StubObserveClaudeUsagePreferencesUseCase: ObserveClaudeUsagePreferencesUseCase {
    private let stream: AsyncStream<ClaudeUsagePreferences>
    private let continuation: AsyncStream<ClaudeUsagePreferences>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: ClaudeUsagePreferences.self)
    }

    func execute(_ command: Void) async throws -> ObserveClaudeUsagePreferencesResult {
        ObserveClaudeUsagePreferencesResult(preferences: stream)
    }

    func send(_ preferences: ClaudeUsagePreferences) {
        continuation.yield(preferences)
    }

    func finish() {
        continuation.finish()
    }
}

actor SpyUpdateClaudeUsagePreferencesUseCase: UpdateClaudeUsagePreferencesUseCase {
    private enum UpdateFailure: Error { case refused }

    private(set) var saved: [ClaudeUsagePreferences] = []
    private let fails: Bool

    init(fails: Bool = false) {
        self.fails = fails
    }

    func execute(_ command: UpdateClaudeUsagePreferencesCommand) async throws {
        if fails { throw UpdateFailure.refused }
        saved.append(command.preferences)
    }
}

actor SpyShowClaudeUsageUseCase: ShowClaudeUsageUseCase {
    private(set) var callCount = 0

    func execute(_ command: Void) async throws {
        callCount += 1
    }
}

final class StubLoadClaudeMascotUseCase: LoadClaudeMascotUseCase, @unchecked Sendable {
    /// Set before the view model observes.
    var artwork = ClaudeMascotArtwork()

    func execute(_ command: Void) async throws -> LoadClaudeMascotResult {
        LoadClaudeMascotResult(artwork: artwork)
    }
}

import IKonaDomain
import Foundation
import Synchronization

actor FakeClaudeUsageSource: ClaudeUsageSource {
    private var results: [Result<ClaudeUsage.Report, ClaudeUsageError>]
    private(set) var readCount = 0
    private let plan: String?

    /// Returns each result once, then repeats the last.
    init(_ results: [Result<ClaudeUsage.Report, ClaudeUsageError>] = [.success(.limits([]))], plan: String? = nil) {
        self.results = results
        self.plan = plan
    }

    func currentPlan() async -> String? { plan }

    func currentUsage() async throws -> ClaudeUsage.Report {
        readCount += 1
        return try (results.count > 1 ? results.removeFirst() : results[0]).get()
    }
}

final class FakeClaudeActivitySource: ClaudeActivitySource {
    private let stream: AsyncStream<Date>
    let continuation: AsyncStream<Date>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: Date.self)
    }

    func activity() async -> AsyncStream<Date> { stream }
}

actor FakeClaudeUsagePreferencesRepository: ClaudeUsagePreferencesRepository {
    private var preferences: ClaudeUsagePreferences
    private var continuations: [AsyncStream<ClaudeUsagePreferences>.Continuation] = []

    init(isEnabled: Bool = true, isPinned: Bool = true) {
        preferences = ClaudeUsagePreferences(isEnabled: isEnabled, isPinned: isPinned)
    }

    func load() -> ClaudeUsagePreferences { preferences }

    func save(_ preferences: ClaudeUsagePreferences) {
        self.preferences = preferences
        continuations.forEach { $0.yield(preferences) }
    }

    func changes() -> AsyncStream<ClaudeUsagePreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: ClaudeUsagePreferences.self)
        continuations.append(continuation)
        continuation.yield(preferences)
        return stream
    }
}

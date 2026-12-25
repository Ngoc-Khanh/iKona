import Foundation
import IKonaDomain

/// The Claude Usage state shared by its use cases.
public actor ClaudeUsageStore {
    private var snapshot = ClaudeUsageSnapshot()
    private var continuations: [Int: AsyncStream<ClaudeUsageSnapshot>.Continuation] = [:]
    private var nextSubscriberID = 0
    private(set) var lastAttempt: Date?
    private(set) var lastActivity: Date?
    /// The last reading checked for alerts, so a reading taken while viewing is checked too.
    private var alertBaseline: ClaudeUsage?
    private var isInUse = false

    public init() {}

    /// The current snapshot first, then every change.
    func snapshots() -> AsyncStream<ClaudeUsageSnapshot> {
        let (stream, continuation) = AsyncStream.makeStream(of: ClaudeUsageSnapshot.self)
        let subscriberID = nextSubscriberID
        nextSubscriberID += 1
        continuations[subscriberID] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(subscriberID) }
        }
        continuation.yield(snapshot)
        return stream
    }

    /// Starts a reading unless one is running or `isDue` refuses.
    func beginReading(at now: Date, isDue: @Sendable (_ lastAttempt: Date?, _ lastActivity: Date?) -> Bool) -> Bool {
        guard !snapshot.isRefreshing, isDue(lastAttempt, lastActivity) else { return false }
        lastAttempt = now
        snapshot.usage = snapshot.usage?.pruned(at: now)
        snapshot.isRefreshing = true
        publish()
        return true
    }

    func finishReading(_ result: Result<ClaudeUsage, ClaudeUsageError>) {
        switch result {
        case .success(let usage):
            snapshot.usage = usage
            snapshot.error = nil
        case .failure(let error):
            snapshot.error = error
        }
        snapshot.isRefreshing = false
        publish()
    }

    func cancelReading() {
        lastAttempt = nil
        snapshot.isRefreshing = false
        publish()
    }

    func recordActivity(_ date: Date) {
        lastActivity = max(date, lastActivity ?? date)
    }

    /// Returns whether this call started a period of use.
    func beginUse() -> Bool {
        guard !isInUse else { return false }
        isInUse = true
        return true
    }

    /// Ends the period of use unless activity arrived in the meantime.
    func endUse(ifNot isStillInUse: @Sendable (Date?) -> Bool) -> Bool {
        guard !isStillInUse(lastActivity) else { return false }
        isInUse = false
        return true
    }

    /// Forgets the period of use when monitoring stops.
    func resetUse() {
        isInUse = false
        lastActivity = nil
    }

    /// The reading not yet checked for alerts, with the one checked before it.
    func takeAlertCandidate() -> (previous: ClaudeUsage?, current: ClaudeUsage)? {
        guard let current = snapshot.usage, current.readAt != alertBaseline?.readAt else { return nil }
        let previous = alertBaseline
        alertBaseline = current
        return (previous, current)
    }

    private func publish() {
        for continuation in continuations.values {
            continuation.yield(snapshot)
        }
    }

    private func removeSubscriber(_ subscriberID: Int) {
        continuations[subscriberID] = nil
    }
}

import IKonaDomain

/// What the island announces, written by the monitor and read by the ViewModel.
public actor UpcomingEventStore {
    private var snapshot: UpcomingEventSnapshot?
    private var continuations: [Int: AsyncStream<UpcomingEventSnapshot?>.Continuation] = [:]
    private var nextID = 0

    public init() {}

    func set(_ snapshot: UpcomingEventSnapshot?) {
        guard self.snapshot != snapshot else { return }
        self.snapshot = snapshot
        continuations.values.forEach { $0.yield(snapshot) }
    }

    func snapshots() -> AsyncStream<UpcomingEventSnapshot?> {
        let (stream, continuation) = AsyncStream.makeStream(of: UpcomingEventSnapshot?.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { await self?.remove(id) } }
        continuation.yield(snapshot)
        return stream
    }

    private func remove(_ id: Int) { continuations[id] = nil }
}

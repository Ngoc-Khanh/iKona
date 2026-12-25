import IKonaDomain

/// The state the island's lock icon shows, shared by the LockScreen use cases.
public actor LockScreenStore {
    private var state = LockIndicatorState.hidden
    private var continuations: [Int: AsyncStream<LockIndicatorState>.Continuation] = [:]
    private var nextID = 0

    public init() {}

    public func update(_ state: LockIndicatorState) {
        guard state != self.state else { return }
        self.state = state
        continuations.values.forEach { $0.yield(state) }
    }

    public func states() -> AsyncStream<LockIndicatorState> {
        let (stream, continuation) = AsyncStream.makeStream(of: LockIndicatorState.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { await self?.remove(id) } }
        continuation.yield(state)
        return stream
    }

    private func remove(_ id: Int) { continuations[id] = nil }
}

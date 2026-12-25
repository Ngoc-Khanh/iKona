import IKonaDomain

/// Starts each stream with `initial`; `send(_:)` reports a change to every subscriber.
actor FakeScreenTakeoverSource: ScreenTakeoverSource {
    private let initial: ScreenTakeover
    private var continuations: [AsyncStream<ScreenTakeover>.Continuation] = []
    private(set) var subscriptions = 0

    init(initial: ScreenTakeover = .none) { self.initial = initial }

    func takeovers() -> AsyncStream<ScreenTakeover> {
        subscriptions += 1
        let (stream, continuation) = AsyncStream.makeStream(of: ScreenTakeover.self)
        continuations.append(continuation)
        continuation.yield(initial)
        return stream
    }

    func send(_ takeover: ScreenTakeover) { continuations.forEach { $0.yield(takeover) } }
}

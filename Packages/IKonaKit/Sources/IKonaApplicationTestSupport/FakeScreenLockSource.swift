import IKonaDomain

public actor FakeScreenLockSource: ScreenLockSource {
    private let initial: ScreenLockState
    private var continuations: [AsyncStream<ScreenLockState>.Continuation] = []
    public private(set) var subscriptions = 0

    public init(initial: ScreenLockState = .unlocked) { self.initial = initial }

    public func lockStates() -> AsyncStream<ScreenLockState> {
        subscriptions += 1
        let (stream, continuation) = AsyncStream.makeStream(of: ScreenLockState.self)
        continuations.append(continuation)
        continuation.yield(initial)
        return stream
    }

    public func send(_ state: ScreenLockState) { continuations.forEach { $0.yield(state) } }
}

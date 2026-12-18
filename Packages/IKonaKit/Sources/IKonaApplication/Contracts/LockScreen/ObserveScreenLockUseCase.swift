import IKonaDomain

public struct ObserveScreenLockResult: Sendable {
    /// The state the island's lock icon shows: the current value first, then every change.
    public let states: AsyncStream<ScreenLockState>

    public init(states: AsyncStream<ScreenLockState>) { self.states = states }
}

public protocol ObserveScreenLockUseCase: UseCase<Void, ObserveScreenLockResult> {}

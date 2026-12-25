import IKonaDomain

public struct ObserveScreenLockResult: Sendable {
    /// What the island's lock indicator shows: the current value first, then every change.
    public let states: AsyncStream<LockIndicatorState>

    public init(states: AsyncStream<LockIndicatorState>) { self.states = states }
}

public protocol ObserveScreenLockUseCase: UseCase<Void, ObserveScreenLockResult> {}

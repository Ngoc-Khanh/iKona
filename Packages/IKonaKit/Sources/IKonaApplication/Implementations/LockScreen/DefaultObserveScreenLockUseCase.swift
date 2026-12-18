import IKonaDomain

public struct DefaultObserveScreenLockUseCase: ObserveScreenLockUseCase {
    private let store: LockScreenStore

    public init(store: LockScreenStore) { self.store = store }

    public func execute(_ command: Void) async throws -> ObserveScreenLockResult {
        ObserveScreenLockResult(states: await store.states())
    }
}

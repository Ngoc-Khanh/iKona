public struct DefaultObserveUpcomingEventUseCase: ObserveUpcomingEventUseCase {
    private let store: UpcomingEventStore

    public init(store: UpcomingEventStore) { self.store = store }

    public func execute(_ command: Void) async throws -> ObserveUpcomingEventResult {
        ObserveUpcomingEventResult(snapshots: await store.snapshots())
    }
}

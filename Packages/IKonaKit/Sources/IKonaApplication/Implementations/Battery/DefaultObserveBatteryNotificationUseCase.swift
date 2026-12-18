import IKonaDomain

public struct DefaultObserveBatteryNotificationUseCase: ObserveBatteryNotificationUseCase {
    private let store: BatteryNotificationStore

    public init(store: BatteryNotificationStore) {
        self.store = store
    }

    public func execute(_ command: Void) async throws -> ObserveBatteryNotificationResult {
        ObserveBatteryNotificationResult(snapshots: await store.snapshots())
    }
}

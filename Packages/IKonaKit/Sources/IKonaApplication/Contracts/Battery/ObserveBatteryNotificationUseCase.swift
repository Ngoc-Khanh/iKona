import IKonaDomain

public struct ObserveBatteryNotificationResult: Sendable {
    public let snapshots: AsyncStream<BatteryNotificationSnapshot?>

    public init(snapshots: AsyncStream<BatteryNotificationSnapshot?>) {
        self.snapshots = snapshots
    }
}

public protocol ObserveBatteryNotificationUseCase: UseCase<Void, ObserveBatteryNotificationResult> {}

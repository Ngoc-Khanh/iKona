import IKonaDomain

/// The battery notice on screen, written by the monitor and read by the ViewModel.
public actor BatteryNotificationStore {
    private var snapshot: BatteryNotificationSnapshot?
    private var generation: UInt64 = 0
    private var continuations: [Int: AsyncStream<BatteryNotificationSnapshot?>.Continuation] = [:]
    private var nextSubscriberID = 0

    public init() {}

    public var currentSnapshot: BatteryNotificationSnapshot? { snapshot }

    func begin(kind: BatteryNoticeKind, status: BatteryStatus) -> BatteryNotificationSnapshot {
        generation &+= 1
        let next = BatteryNotificationSnapshot(
            activityID: "battery.notification.\(generation)",
            generation: generation,
            kind: kind,
            status: status
        )
        snapshot = next
        publish()
        return next
    }

    func update(_ status: BatteryStatus, generation expected: UInt64) {
        guard var current = snapshot, current.generation == expected, current.status != status else { return }
        current.status = status
        snapshot = current
        publish()
    }

    @discardableResult
    func clear(generation expected: UInt64) -> BatteryNotificationSnapshot? {
        guard let current = snapshot, current.generation == expected else { return nil }
        snapshot = nil
        publish()
        return current
    }

    func snapshots() -> AsyncStream<BatteryNotificationSnapshot?> {
        let (stream, continuation) = AsyncStream.makeStream(of: BatteryNotificationSnapshot?.self)
        let subscriberID = nextSubscriberID
        nextSubscriberID += 1
        continuations[subscriberID] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(subscriberID) }
        }
        continuation.yield(snapshot)
        return stream
    }

    private func publish() {
        for continuation in continuations.values { continuation.yield(snapshot) }
    }

    private func removeSubscriber(_ subscriberID: Int) {
        continuations[subscriberID] = nil
    }
}

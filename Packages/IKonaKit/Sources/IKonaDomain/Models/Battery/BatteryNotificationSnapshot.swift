/// The battery notice currently owned by the feature. `status` follows the battery while it is shown.
public struct BatteryNotificationSnapshot: Sendable, Equatable {
    public let activityID: String
    public let generation: UInt64
    public let kind: BatteryNoticeKind
    public var status: BatteryStatus

    public init(activityID: String, generation: UInt64, kind: BatteryNoticeKind, status: BatteryStatus) {
        self.activityID = activityID
        self.generation = generation
        self.kind = kind
        self.status = status
    }
}

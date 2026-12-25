import IKonaDomain

public struct ObserveUpcomingEventResult: Sendable {
    /// `nil` while the calendar is off or cannot be read.
    public let snapshots: AsyncStream<UpcomingEventSnapshot?>

    public init(snapshots: AsyncStream<UpcomingEventSnapshot?>) { self.snapshots = snapshots }
}

/// Streams what `MonitorCalendarUseCase` announces.
public protocol ObserveUpcomingEventUseCase: UseCase<Void, ObserveUpcomingEventResult> {}

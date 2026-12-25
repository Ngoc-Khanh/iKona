import IKonaDomain

public struct ObserveEventCalendarsResult: Sendable {
    /// The calendars now, then after every change.
    public let snapshots: AsyncStream<EventCalendarsSnapshot>

    public init(snapshots: AsyncStream<EventCalendarsSnapshot>) { self.snapshots = snapshots }
}

/// Streams the user's calendars, hidden ones included.
public protocol ObserveEventCalendarsUseCase: UseCase<Void, ObserveEventCalendarsResult> {}

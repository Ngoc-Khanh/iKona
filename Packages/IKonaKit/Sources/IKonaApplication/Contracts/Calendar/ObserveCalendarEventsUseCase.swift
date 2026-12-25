import Foundation
import IKonaDomain

public struct ObserveCalendarEventsCommand: Sendable, Equatable {
    public let interval: DateInterval

    public init(interval: DateInterval) { self.interval = interval }
}

public struct ObserveCalendarEventsResult: Sendable {
    /// The events now, then again whenever they, the preferences or the current minute change.
    public let snapshots: AsyncStream<CalendarEventsSnapshot>

    public init(snapshots: AsyncStream<CalendarEventsSnapshot>) { self.snapshots = snapshots }
}

/// Streams the events that overlap an interval, without those of hidden calendars.
public protocol ObserveCalendarEventsUseCase: UseCase<ObserveCalendarEventsCommand, ObserveCalendarEventsResult> {}

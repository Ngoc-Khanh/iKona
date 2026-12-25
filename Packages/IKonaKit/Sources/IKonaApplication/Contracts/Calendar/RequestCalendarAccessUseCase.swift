import IKonaDomain

public struct RequestCalendarAccessResult: Sendable, Equatable {
    public let access: CalendarAccess

    public init(access: CalendarAccess) { self.access = access }
}

/// Asks the user to let iKona read their events. Call it only after a click.
public protocol RequestCalendarAccessUseCase: UseCase<Void, RequestCalendarAccessResult> {}

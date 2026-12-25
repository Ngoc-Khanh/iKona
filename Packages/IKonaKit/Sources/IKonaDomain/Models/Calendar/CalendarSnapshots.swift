import Foundation

/// What a page of the calendar shows, as read at `now`.
public struct CalendarEventsSnapshot: Sendable, Equatable {
    public let access: CalendarAccess
    /// Empty without access.
    public let events: [CalendarEvent]
    public let now: Date

    public init(access: CalendarAccess, events: [CalendarEvent], now: Date) {
        self.access = access
        self.events = events
        self.now = now
    }
}

/// The user's calendars, for choosing which ones to show.
public struct EventCalendarsSnapshot: Sendable, Equatable {
    public let access: CalendarAccess
    public let calendars: [EventCalendar]

    public init(access: CalendarAccess, calendars: [EventCalendar]) {
        self.access = access
        self.calendars = calendars
    }
}

/// The event the island announces, as read at `now`.
public struct UpcomingEventSnapshot: Sendable, Equatable {
    /// The event on or about to start.
    public var event: CalendarEvent?
    /// The event of the last alert. It stays after the alert leaves, for a card the pointer still holds.
    public var alert: CalendarEvent?
    /// The island activity `alert` belongs to.
    public var alertActivityID: String?
    public var now: Date

    public init(event: CalendarEvent? = nil, alert: CalendarEvent? = nil, alertActivityID: String? = nil, now: Date) {
        self.event = event
        self.alert = alert
        self.alertActivityID = alertActivityID
        self.now = now
    }
}

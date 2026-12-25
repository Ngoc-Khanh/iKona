import Foundation

/// One occurrence of an event.
public struct CalendarEvent: Sendable, Equatable, Identifiable {
    /// Different for every occurrence, and for one that moved to another time.
    public let id: String
    /// What the calendar app opens this occurrence by. It means nothing outside the event source.
    public let itemID: String
    public let calendarID: EventCalendar.ID
    public let title: String
    public let start: Date
    public let end: Date
    public let isAllDay: Bool
    public let color: CalendarColor
    public let location: String?
    /// The event's video call.
    public let callURL: URL?

    public init(
        itemID: String, calendarID: EventCalendar.ID, title: String, start: Date, end: Date, isAllDay: Bool = false,
        color: CalendarColor, location: String? = nil, callURL: URL? = nil
    ) {
        id = "\(itemID)@\(start.timeIntervalSinceReferenceDate)"
        self.itemID = itemID
        self.calendarID = calendarID
        self.title = title
        self.start = start
        self.end = max(start, end)
        self.isAllDay = isAllDay
        self.color = color
        self.location = location
        self.callURL = callURL
    }

    public func isPast(at now: Date) -> Bool { !(now < end) }

    public func isOngoing(at now: Date) -> Bool { !(now < start) && now < end }

    /// Whole minutes until the start, rounded up; 0 once it has started.
    public func minutesUntilStart(from now: Date) -> Int { Self.minutes(from: now, to: start) }

    /// Whole minutes until the end, rounded up.
    public func minutesUntilEnd(from now: Date) -> Int { Self.minutes(from: now, to: end) }

    /// How much of the event has passed, from 0 to 1.
    public func progress(at now: Date) -> Double {
        let length = end.timeIntervalSince(start)
        return length > 0 ? min(max(now.timeIntervalSince(start) / length, 0), 1) : 1
    }

    private static func minutes(from now: Date, to date: Date) -> Int {
        max(0, Int((date.timeIntervalSince(now) / 60).rounded(.up)))
    }
}

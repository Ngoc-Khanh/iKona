import Foundation

/// A month's events day by day.
public struct CalendarAgenda: Sendable, Equatable {
    /// The one thing to say about a day.
    public struct Notice: Sendable, Equatable {
        public let day: Date
        /// `nil` when the day has nothing, or nothing more.
        public let event: CalendarEvent?
        /// The day had events, and all of them are over.
        public let isFinished: Bool
        /// How many events the day has besides `event`; today only those that are not over.
        public let moreCount: Int

        public init(day: Date, event: CalendarEvent?, isFinished: Bool, moreCount: Int = 0) {
            self.day = day
            self.event = event
            self.isFinished = isFinished
            self.moreCount = moreCount
        }
    }

    public static let maximumColorsPerDay = 3

    public let month: CalendarMonth
    private let eventsByDay: [Date: [CalendarEvent]]
    private let dates: [Date]
    private let now: Date
    private let today: Date

    /// An event over several days belongs to each of them.
    public init(events: [CalendarEvent], month: CalendarMonth, now: Date, calendar: Calendar) {
        self.month = month
        dates = month.days.map(\.date)
        self.now = now
        today = calendar.startOfDay(for: now)
        var eventsByDay: [Date: [CalendarEvent]] = [:]
        let sorted = events.sorted {
            ($0.isAllDay ? 0 : 1, $0.start, $0.title, $0.id) < ($1.isAllDay ? 0 : 1, $1.start, $1.title, $1.id)
        }
        // One that ends as the month begins is over by then.
        for event in sorted where !(event.start < month.start) || event.end > month.start {
            var day = calendar.startOfDay(for: max(event.start, month.start))
            repeat {
                if month.contains(day) { eventsByDay[day, default: []].append(event) }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day).map(calendar.startOfDay), next > day else { break }
                day = next
            } while day < min(event.end, month.interval.end)
        }
        self.eventsByDay = eventsByDay
    }

    /// What to say about `selected`, or without one about the month's first day with events. Today it is the event
    /// on now or next, as in the compact island, then one that lasts all day; any other day its first. `nil` for a
    /// month with nothing to say.
    public func notice(selected: Date?) -> Notice? {
        guard let day = dates.first(where: { $0 == selected }) ?? dates.first(where: { eventsByDay[$0] != nil }) else { return nil }
        let events = events(on: day)
        guard day == today else {
            return Notice(day: day, event: events.first, isFinished: false, moreCount: max(0, events.count - 1))
        }
        let left = events.filter { !$0.isPast(at: now) }
        let appointments = UpcomingEventSchedule.appointments(in: left, now: now)
        let event = UpcomingEventSchedule.current(in: appointments, now: now) ?? appointments.first ?? left.first
        return Notice(day: day, event: event, isFinished: event == nil && !events.isEmpty, moreCount: max(0, left.count - 1))
    }

    public func events(on day: Date) -> [CalendarEvent] { eventsByDay[day] ?? [] }

    /// The different colours of a day's events, in their order.
    public func colors(on day: Date) -> [CalendarColor] {
        var colors: [CalendarColor] = []
        for event in events(on: day) where !colors.contains(event.color) {
            colors.append(event.color)
            if colors.count == Self.maximumColorsPerDay { break }
        }
        return colors
    }
}

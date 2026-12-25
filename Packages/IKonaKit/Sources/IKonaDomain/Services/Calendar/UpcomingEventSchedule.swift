import Foundation

/// Which event the island announces at one moment, and when to look again.
public struct UpcomingEventSchedule: Sendable, Equatable {
    /// How far ahead the events given to `init` should reach.
    public static let horizon: TimeInterval = 24 * 60 * 60
    /// From this long before its start an event shows even while another is on.
    static let handover: TimeInterval = 15 * 60
    /// How long before its start an event is announced at all.
    static let soon: TimeInterval = 60 * 60

    /// The event on now, or starting within the hour.
    public let event: CalendarEvent?
    /// Events within the lead time that have not been announced.
    public let due: [CalendarEvent]
    /// The next moment something changes: a minute count, a start, an end or an alert.
    public let nextCheck: Date

    public init(events: [CalendarEvent], now: Date, leadMinutes: Int, announced: Set<CalendarEvent.ID>) {
        let timed = Self.appointments(in: events, now: now)
        let lead = TimeInterval(leadMinutes * 60)
        let event = Self.current(in: timed, now: now) ?? Self.next(in: timed, now: now, within: Self.soon)
        self.event = event
        due = timed.filter { $0.start > now && $0.start.timeIntervalSince(now) <= lead && !announced.contains($0.id) }

        var moments = timed.flatMap { event in
            [Self.soon, Self.handover, lead, 0].map { event.start.addingTimeInterval(-$0) } + [event.end]
        }
        if let event {
            // Counts change on whole minutes before the start, or before the end once it is on.
            let target = event.start > now ? event.start : event.end
            let seconds = target.timeIntervalSince(now)
            moments.append(target.addingTimeInterval(-(seconds / 60).rounded(.up) * 60 + 60))
        }
        nextCheck = moments.filter { $0 > now }.min().map { min($0, now + Self.horizon / 2) } ?? now + Self.horizon / 2
    }

    /// The events at a set time that are not over, by start. Something that lasts for days is a trip or a holiday,
    /// not an appointment.
    static func appointments(in events: [CalendarEvent], now: Date) -> [CalendarEvent] {
        events.filter { !$0.isAllDay && !$0.isPast(at: now) && $0.end.timeIntervalSince($0.start) < horizon }
            .sorted { ($0.start, $0.id) < ($1.start, $1.id) }
    }

    /// The appointment about to start, or else the one on now that started last.
    static func current(in appointments: [CalendarEvent], now: Date) -> CalendarEvent? {
        next(in: appointments, now: now, within: handover) ?? appointments.last { $0.isOngoing(at: now) }
    }

    private static func next(in appointments: [CalendarEvent], now: Date, within limit: TimeInterval) -> CalendarEvent? {
        appointments.first { $0.start > now && $0.start.timeIntervalSince(now) <= limit }
    }
}

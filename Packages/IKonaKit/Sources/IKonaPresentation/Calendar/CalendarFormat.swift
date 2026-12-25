import Foundation
import IKonaDomain

/// The calendar's texts. Dates follow the user's region, words the app's language.
enum CalendarFormat {
    /// The month's name, or its number and year outside the current year, both short enough to sit beside the notch.
    static func monthTitle(_ month: Date, now: Date, calendar: Calendar) -> String {
        guard calendar.isDate(month, equalTo: now, toGranularity: .year) else {
            return "\(calendar.component(.month, from: month))/\(calendar.component(.year, from: month))"
        }
        let name = calendar.standaloneMonthSymbols[calendar.component(.month, from: month) - 1]
        return capitalized(name)
    }

    static func weekday(_ day: Date, calendar: Calendar) -> String {
        capitalized(day.formatted(style(calendar).weekday(.wide)))
    }

    /// The day and its month, in the region's order.
    static func date(_ day: Date, calendar: Calendar) -> String {
        day.formatted(style(calendar).day().month(.wide))
    }

    static func fullDate(_ day: Date, calendar: Calendar) -> String {
        day.formatted(style(calendar).weekday(.wide).day().month(.wide).year())
    }

    static func time(_ date: Date, calendar: Calendar) -> String {
        date.formatted(style(calendar).hour().minute())
    }

    /// The compact island's time to the start, as wide as the date on the other side so the two sit evenly.
    static func compactMinutes(_ minutes: Int) -> String { "\(minutes)′" }

    /// How far the event is, for the line below the compact island.
    static func distance(_ event: CalendarEvent, now: Date) -> String {
        event.isOngoing(at: now)
            ? String(localized: "\(duration(minutes: event.minutesUntilEnd(from: now))) left", bundle: .module)
            : String(localized: "in \(duration(minutes: event.minutesUntilStart(from: now)))", bundle: .module)
    }

    /// The event card's second line: how far the event is while that helps, today and within the hour, or else when
    /// it takes place.
    static func cardDetail(_ event: CalendarEvent, on day: Date, now: Date, calendar: Calendar) -> String {
        if lastsAllDay(event, on: day, calendar: calendar) { return String(localized: "All day", bundle: .module) }
        let start = time(event.start, calendar: calendar)
        if calendar.isDate(day, inSameDayAs: now), !event.isPast(at: now) {
            if event.isOngoing(at: now) { return capitalized(distance(event, now: now)) }
            if event.minutesUntilStart(from: now) < 60 { return "\(start) · \(distance(event, now: now))" }
        }
        return "\(start) – \(time(event.end, calendar: calendar))"
    }

    /// The time beside an event in the day's list: its start, or its end when it started on an earlier day.
    static func listTime(_ event: CalendarEvent, on day: Date, calendar: Calendar) -> String {
        if lastsAllDay(event, on: day, calendar: calendar) { return String(localized: "All day", bundle: .module) }
        return event.start < calendar.startOfDay(for: day)
            ? "– \(time(event.end, calendar: calendar))"
            : time(event.start, calendar: calendar)
    }

    /// The alert's second line: when the event starts, and where.
    static func alertDetail(_ event: CalendarEvent, now: Date) -> String {
        let minutes = event.minutesUntilStart(from: now)
        let time = minutes > 0
            ? String(localized: "Starts in \(duration(minutes: minutes))", bundle: .module)
            : String(localized: "Now", bundle: .module)
        return [time, event.location].compactMap { $0 }.joined(separator: " · ")
    }

    /// Whether the event leaves no part of `day` free, as the middle day of a trip.
    private static func lastsAllDay(_ event: CalendarEvent, on day: Date, calendar: Calendar) -> Bool {
        guard !event.isAllDay, let interval = calendar.dateInterval(of: .day, for: day) else { return event.isAllDay }
        return !(interval.start < event.start) && !(event.end < interval.end)
    }

    private static func capitalized(_ text: String) -> String { text.prefix(1).localizedUppercase + text.dropFirst() }

    private static func duration(minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    private static func style(_ calendar: Calendar) -> Date.FormatStyle {
        Date.FormatStyle(locale: calendar.locale ?? .current, calendar: calendar, timeZone: calendar.timeZone)
    }
}

import EventKit
import IKonaDomain

/// Turns EventKit's objects into Domain values.
nonisolated enum EventKitEventMapper {
    static func access(from status: EKAuthorizationStatus) -> CalendarAccess {
        switch status {
        case .fullAccess: .granted
        case .notDetermined: .notDetermined
        default: .denied
        }
    }

    static func calendar(_ calendar: EKCalendar) -> EventCalendar {
        EventCalendar(id: calendar.calendarIdentifier, title: calendar.title, account: calendar.source?.title ?? "",
                      color: color(calendar.cgColor))
    }

    /// `nil` for an event that was cancelled, or that the user declined.
    static func event(_ event: EKEvent) -> CalendarEvent? {
        guard event.status != .canceled, let start = event.startDate, let end = event.endDate,
              event.attendees?.contains(where: { $0.isCurrentUser && $0.participantStatus == .declined }) != true
        else { return nil }
        let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return CalendarEvent(
            itemID: itemID(event.calendarItemIdentifier, start: start, repeats: event.hasRecurrenceRules || event.isDetached),
            calendarID: event.calendar?.calendarIdentifier ?? "", title: title.isEmpty ? event.calendar?.title ?? "" : title,
            start: start, end: end, isAllDay: event.isAllDay, color: color(event.calendar?.cgColor),
            location: place(event.location),
            callURL: MeetingLinkFinder.link(in: [event.url?.absoluteString, event.location, event.notes])
        )
    }

    /// The path the Calendar app opens an event by. One that repeats needs its date too, or the first
    /// occurrence opens.
    static func itemID(_ identifier: String, start: Date, repeats: Bool) -> String {
        guard repeats else { return identifier }
        let style = Date.ISO8601FormatStyle(dateSeparator: .omitted, timeSeparator: .omitted, timeZone: .gmt)
        return "\(start.formatted(style))/\(identifier)"
    }

    /// The first line of a location, unless it is only a link.
    static func place(_ location: String?) -> String? {
        guard let line = location?.split(whereSeparator: \.isNewline).first?.trimmingCharacters(in: .whitespaces),
              !line.isEmpty, !line.lowercased().hasPrefix("http")
        else { return nil }
        return line
    }

    static func color(_ color: CGColor?) -> CalendarColor {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let parts = color?.converted(to: space, intent: .defaultIntent, options: nil)?.components, parts.count >= 3
        else { return CalendarColor(red: 0.56, green: 0.56, blue: 0.58) }
        let clamped = parts.map { min(max(Double($0), 0), 1) }
        return CalendarColor(red: clamped[0], green: clamped[1], blue: clamped[2])
    }
}

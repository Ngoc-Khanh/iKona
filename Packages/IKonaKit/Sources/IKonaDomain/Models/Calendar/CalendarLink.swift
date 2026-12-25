import Foundation

/// Something outside iKona the calendar can open.
public enum CalendarLink: Sendable, Equatable {
    case call(URL)
    /// The event in the user's calendar app.
    case event(CalendarEvent)
    /// Where the user allows access after refusing it.
    case privacySettings
}

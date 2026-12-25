import Foundation

/// The user's calendars and events.
public protocol CalendarEventSource: Sendable {
    func access() async -> CalendarAccess
    /// Asks the user, once; later calls return their answer. Throws `CalendarError.accessRequestFailed`.
    func requestAccess() async throws -> CalendarAccess
    /// Empty without access.
    func calendars() async -> [EventCalendar]
    /// Every event that overlaps `interval` and was not cancelled or declined. Empty without access.
    func events(in interval: DateInterval) async -> [CalendarEvent]
    /// A value whenever calendars, events, access, or the clock's date or time zone may have changed.
    func changes() async -> AsyncStream<Void>
}

/// Opens calls, events and settings in other apps.
public protocol CalendarOpener: Sendable {
    /// Throws `CalendarError.linkUnavailable`.
    func open(_ link: CalendarLink) async throws
}

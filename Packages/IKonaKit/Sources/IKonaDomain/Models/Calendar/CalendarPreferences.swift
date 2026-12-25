public struct CalendarPreferences: Sendable, Equatable {
    public var isEnabled: Bool
    /// Shows the next event in the compact island when nothing else is there.
    public var showsUpcomingEvent: Bool
    public var alertsBeforeEvent: Bool
    public var alertLeadMinutes: Int
    /// Calendars left out everywhere. A new calendar is shown.
    public var hiddenCalendarIDs: Set<EventCalendar.ID>

    public static let leadMinuteChoices = [5, 10, 15]
    public static let `default` = Self(
        isEnabled: true, showsUpcomingEvent: true, alertsBeforeEvent: true, alertLeadMinutes: 5, hiddenCalendarIDs: []
    )

    /// A lead time that is not one of `leadMinuteChoices` becomes the default one.
    public init(isEnabled: Bool, showsUpcomingEvent: Bool, alertsBeforeEvent: Bool, alertLeadMinutes: Int,
                hiddenCalendarIDs: Set<EventCalendar.ID>) {
        self.isEnabled = isEnabled
        self.showsUpcomingEvent = showsUpcomingEvent
        self.alertsBeforeEvent = alertsBeforeEvent
        self.alertLeadMinutes = Self.leadMinuteChoices.contains(alertLeadMinutes) ? alertLeadMinutes : 5
        self.hiddenCalendarIDs = hiddenCalendarIDs
    }
}

import IKonaDomain

struct CalendarPreferencesMapper {
    private enum Key {
        static let enabled = "isEnabled"
        static let upcoming = "showsUpcomingEvent"
        static let alerts = "alertsBeforeEvent"
        static let lead = "alertLeadMinutes"
        static let hidden = "hiddenCalendarIDs"
    }

    func dictionary(from preferences: CalendarPreferences) -> [String: Any] {
        [
            Key.enabled: preferences.isEnabled,
            Key.upcoming: preferences.showsUpcomingEvent,
            Key.alerts: preferences.alertsBeforeEvent,
            Key.lead: preferences.alertLeadMinutes,
            Key.hidden: preferences.hiddenCalendarIDs.sorted(),
        ]
    }

    /// Missing or mistyped values fall back to the defaults.
    func preferences(from dictionary: [String: Any]?) -> CalendarPreferences {
        let fallback = CalendarPreferences.default
        return CalendarPreferences(
            isEnabled: dictionary?[Key.enabled] as? Bool ?? fallback.isEnabled,
            showsUpcomingEvent: dictionary?[Key.upcoming] as? Bool ?? fallback.showsUpcomingEvent,
            alertsBeforeEvent: dictionary?[Key.alerts] as? Bool ?? fallback.alertsBeforeEvent,
            alertLeadMinutes: dictionary?[Key.lead] as? Int ?? fallback.alertLeadMinutes,
            hiddenCalendarIDs: (dictionary?[Key.hidden] as? [String]).map(Set.init) ?? fallback.hiddenCalendarIDs
        )
    }
}

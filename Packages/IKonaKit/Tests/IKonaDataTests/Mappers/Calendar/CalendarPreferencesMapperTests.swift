@testable import IKonaData
import IKonaDomain
import Testing

@Suite("CalendarPreferencesMapper")
struct CalendarPreferencesMapperTests {
    private let mapper = CalendarPreferencesMapper()

    @Test("preferences survive a round trip")
    func roundTrip() {
        let preferences = CalendarPreferences(isEnabled: false, showsUpcomingEvent: false, alertsBeforeEvent: false,
                                              alertLeadMinutes: 15, hiddenCalendarIDs: ["b", "a"])
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)) == preferences)
    }

    @Test("missing, mistyped and unknown values fall back")
    func fallback() {
        #expect(mapper.preferences(from: nil) == .default)
        #expect(mapper.preferences(from: ["isEnabled": "no", "alertLeadMinutes": 7, "hiddenCalendarIDs": 3]) == .default)
    }
}

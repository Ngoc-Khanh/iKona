import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("NSWorkspaceCalendarOpener")
struct NSWorkspaceCalendarOpenerTests {
    @Test("calls open their link, events open in Calendar and access opens its privacy pane")
    func urls() throws {
        let call = try #require(URL(string: "https://zoom.us/j/1"))
        let event = CalendarEvent(itemID: "20261224T014000Z/ABC:1", calendarID: "work", title: "a", start: .distantPast,
                                  end: .distantPast, color: .init(red: 0, green: 0, blue: 0))
        #expect(NSWorkspaceCalendarOpener.url(for: .call(call)) == call)
        #expect(NSWorkspaceCalendarOpener.url(for: .event(event))?.absoluteString
            == "ical://ekevent/20261224T014000Z/ABC:1?method=show&options=more")
        #expect(NSWorkspaceCalendarOpener.url(for: .privacySettings)?.scheme == "x-apple.systempreferences")
    }
}

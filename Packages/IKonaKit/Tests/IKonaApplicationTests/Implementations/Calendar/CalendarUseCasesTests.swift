import Foundation
import IKonaApplication
import IKonaDomain
import Testing

@Suite("Calendar use cases", .timeLimit(.minutes(1)))
struct CalendarUseCasesTests {
    private let now = Date(timeIntervalSinceReferenceDate: 30)
    private let color = CalendarColor(red: 1, green: 0, blue: 0)
    private var day: DateInterval { DateInterval(start: now, duration: 86_400) }

    private func event(_ calendarID: String) -> CalendarEvent {
        CalendarEvent(itemID: calendarID, calendarID: calendarID, title: calendarID, start: now, end: now + 60, color: color)
    }

    @Test("events leave out hidden calendars and come again on a change and on the minute")
    func events() async throws {
        let source = FakeCalendarEventSource(events: [event("work"), event("home")])
        let preferences = FakeCalendarPreferencesRepository()
        let time = SteppedTimeProvider(now: now)
        let useCase = DefaultObserveCalendarEventsUseCase(
            calendarEventSource: source, preferencesRepository: preferences, timeProvider: time
        )
        var snapshots = try await useCase.execute(.init(interval: day)).snapshots.makeAsyncIterator()
        #expect(await snapshots.next()?.events.map(\.calendarID) == ["work", "home"])

        var hidden = CalendarPreferences.default
        hidden.hiddenCalendarIDs = ["home"]
        await preferences.save(hidden)
        #expect(await snapshots.next()?.events.map(\.calendarID) == ["work"])

        while time.nextWake == nil { await Task.yield() }
        #expect(time.nextWake == Date(timeIntervalSinceReferenceDate: 60))
        time.move(to: Date(timeIntervalSinceReferenceDate: 60))
        #expect(await snapshots.next()?.now == Date(timeIntervalSinceReferenceDate: 60))

        await source.set(access: .denied)
        #expect(await snapshots.next() == .init(access: .denied, events: [], now: time.now))
    }

    @Test("calendars appear once access is granted")
    func calendars() async throws {
        let calendar = EventCalendar(id: "work", title: "Work", account: "iCloud", color: color)
        let source = FakeCalendarEventSource(access: .notDetermined, calendars: [calendar])
        var snapshots = try await DefaultObserveEventCalendarsUseCase(calendarEventSource: source)
            .execute().snapshots.makeAsyncIterator()
        #expect(await snapshots.next() == .init(access: .notDetermined, calendars: []))
        #expect(try await DefaultRequestCalendarAccessUseCase(calendarEventSource: source).execute().access == .granted)
        #expect(await snapshots.next() == .init(access: .granted, calendars: [calendar]))
    }

    @Test("links go to the opener")
    func open() async throws {
        let opener = SpyCalendarOpener()
        try await DefaultOpenCalendarLinkUseCase(calendarOpener: opener).execute(.init(link: .privacySettings))
        #expect(await opener.links == [.privacySettings])
    }

    @Test("saved preferences are observed")
    func preferences() async throws {
        let repository = FakeCalendarPreferencesRepository()
        var values = try await DefaultObserveCalendarPreferencesUseCase(repository: repository)
            .execute().preferences.makeAsyncIterator()
        #expect(await values.next() == .default)
        var changed = CalendarPreferences.default
        changed.alertLeadMinutes = 10
        try await DefaultUpdateCalendarPreferencesUseCase(repository: repository).execute(.init(preferences: changed))
        #expect(await values.next() == changed)
    }
}

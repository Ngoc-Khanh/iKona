import Foundation
@testable import IKonaApplication
import IKonaDomain
import Testing

@Suite("MonitorCalendarUseCase", .timeLimit(.minutes(1)))
struct MonitorCalendarUseCaseTests {
    private let start = Date(timeIntervalSinceReferenceDate: 36_000)
    private let store = UpcomingEventStore()
    private let activities = SpyIslandActivities()
    private let preferences = FakeCalendarPreferencesRepository()

    private func event(_ title: String = "a", at start: Date? = nil, call: Bool = false) -> CalendarEvent {
        CalendarEvent(itemID: title, calendarID: "work", title: title, start: start ?? self.start,
                      end: (start ?? self.start) + 1800, color: .init(red: 1, green: 0, blue: 0),
                      callURL: call ? URL(string: "https://zoom.us/j/1") : nil)
    }

    /// Runs the monitor from `minutes` before `start` for as long as `body` takes.
    private func monitor(
        _ source: FakeCalendarEventSource, minutesBefore minutes: Double,
        body: (SteppedTimeProvider) async throws -> Void
    ) async rethrows {
        let time = SteppedTimeProvider(now: start - minutes * 60)
        let useCase = DefaultMonitorCalendarUseCase(
            calendarEventSource: source, preferencesRepository: preferences, store: store, timeProvider: time,
            presentIslandActivityUseCase: activities.present, dismissIslandActivityUseCase: activities.dismiss
        )
        let task = Task { try await useCase.execute() }
        try await body(time)
        task.cancel()
        _ = await task.result
    }

    private func eventually(_ condition: () async -> Bool, _ location: SourceLocation = #_sourceLocation) async {
        for _ in 0..<2000 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(1))
        }
        Issue.record("The condition never held", sourceLocation: location)
    }

    private func shownIDs() async -> [String] { await activities.shown.map(\.id) }

    @Test("the next event is announced from an hour before, behind everything else")
    func upcoming() async {
        await monitor(FakeCalendarEventSource(events: [event()]), minutesBefore: 90) { time in
            await eventually { time.nextWake == start - 3600 }
            #expect(await shownIDs().isEmpty)
            time.move(to: start - 3600)
            await eventually { await shownIDs() == ["calendar.upcoming"] }
            #expect(await activities.shown.first?.priority == .background)
            #expect(await activities.shown.first?.startedAt == .distantPast)
        }
        #expect(await shownIDs().isEmpty)
    }

    @Test("an alert opens the island five minutes before, once, and leaves by itself")
    func alert() async {
        await monitor(FakeCalendarEventSource(events: [event()]), minutesBefore: 5) { time in
            await eventually { await shownIDs() == ["calendar.upcoming", "calendar.alert.1"] }
            #expect(await activities.shown.last?.alertStyle == .expanded)
            await eventually { time.nextWake == start - 295 }
            time.move(to: start - 295)
            await eventually { await shownIDs() == ["calendar.upcoming"] }
            #expect(await activities.dismissals == [.init(activityID: "calendar.alert.1", waitsForPointerExit: true)])
            await eventually { time.nextWake == start - 240 }
            time.move(to: start - 240)
            await eventually { time.nextWake == start - 180 }
            #expect(await shownIDs() == ["calendar.upcoming"])
        }
    }

    @Test("two events at once make one alert, for the one with a call")
    func simultaneous() async throws {
        await monitor(FakeCalendarEventSource(events: [event("a"), event("b", call: true)]), minutesBefore: 5) { _ in
            await eventually { await shownIDs().contains("calendar.alert.1") }
            var snapshots = await store.snapshots().makeAsyncIterator()
            let snapshot = await snapshots.next() ?? nil
            #expect(snapshot?.alert?.title == "b")
            #expect(snapshot?.alertActivityID == "calendar.alert.1")
        }
    }

    @Test("an event moved to another time is announced again")
    func moved() async {
        let source = FakeCalendarEventSource(events: [event()])
        await monitor(source, minutesBefore: 5) { _ in
            await eventually { await shownIDs().contains("calendar.alert.1") }
            await source.set(events: [event(at: start - 60)])
            await eventually { await shownIDs().contains("calendar.alert.2") }
            #expect(await !shownIDs().contains("calendar.alert.1"))
        }
    }

    @Test("turning parts off, hiding the calendar or losing access takes the event away")
    func off() async {
        let source = FakeCalendarEventSource(events: [event()])
        await monitor(source, minutesBefore: 30) { _ in
            await eventually { await shownIDs() == ["calendar.upcoming"] }
            var changed = CalendarPreferences.default
            changed.showsUpcomingEvent = false
            await preferences.save(changed)
            await eventually { await shownIDs().isEmpty }
            changed = .default
            await preferences.save(changed)
            await eventually { await shownIDs() == ["calendar.upcoming"] }
            changed.hiddenCalendarIDs = ["work"]
            await preferences.save(changed)
            await eventually { await shownIDs().isEmpty }
            await preferences.save(.default)
            await eventually { await shownIDs() == ["calendar.upcoming"] }
            await source.set(access: .denied)
            await eventually { await shownIDs().isEmpty }
            await source.set(access: .granted)
            await eventually { await shownIDs() == ["calendar.upcoming"] }
            changed = .default
            changed.isEnabled = false
            await preferences.save(changed)
            await eventually { await shownIDs().isEmpty }
        }
    }

    @Test("with alerts off nothing opens the island")
    func alertsOff() async {
        var quiet = CalendarPreferences.default
        quiet.alertsBeforeEvent = false
        await preferences.save(quiet)
        await monitor(FakeCalendarEventSource(events: [event()]), minutesBefore: 5) { time in
            await eventually { time.nextWake == start - 240 }
            #expect(await shownIDs() == ["calendar.upcoming"])
        }
    }
}

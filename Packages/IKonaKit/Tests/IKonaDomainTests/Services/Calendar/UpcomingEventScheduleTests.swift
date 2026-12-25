import Foundation
import IKonaDomain
import Testing

@Suite("UpcomingEventSchedule")
struct UpcomingEventScheduleTests {
    private typealias Fixtures = CalendarFixtures
    private let start = Fixtures.date(24, 10)

    private func schedule(_ events: [CalendarEvent], minutesBefore: Double, announced: Set<String> = []) -> UpcomingEventSchedule {
        UpcomingEventSchedule(events: events, now: start - minutesBefore * 60, leadMinutes: 5, announced: announced)
    }

    @Test("an event shows from an hour before until it ends")
    func window() {
        let event = Fixtures.event("a", from: start)
        #expect(schedule([event], minutesBefore: 61).event == nil)
        #expect(schedule([event], minutesBefore: 61).nextCheck == start - 3600)
        #expect(schedule([event], minutesBefore: 60).event == event)
        #expect(schedule([event], minutesBefore: -29).event == event)
        #expect(schedule([event], minutesBefore: -30).event == nil)
    }

    @Test("what is on gives way to the next event a quarter of an hour before it")
    func handover() {
        let current = Fixtures.event("now", from: start - 3600, minutes: 120)
        let next = Fixtures.event("next", from: start)
        #expect(schedule([current, next], minutesBefore: 16).event == current)
        #expect(schedule([current, next], minutesBefore: 15).event == next)
    }

    @Test("all-day events and trips are not announced")
    func longEvents() {
        let events = [
            Fixtures.event("day", from: start, minutes: 24 * 60, isAllDay: true),
            Fixtures.event("trip", from: start, minutes: 48 * 60),
        ]
        #expect(schedule(events, minutesBefore: 5).event == nil)
        #expect(schedule(events, minutesBefore: 5).due.isEmpty)
    }

    @Test("an alert is due within the lead time, once, and never after the start")
    func due() {
        let event = Fixtures.event("a", from: start)
        #expect(schedule([event], minutesBefore: 6).due.isEmpty)
        #expect(schedule([event], minutesBefore: 5).due == [event])
        #expect(schedule([event], minutesBefore: 5, announced: [event.id]).due.isEmpty)
        #expect(schedule([event], minutesBefore: 0).due.isEmpty)
    }

    @Test("the minute count is looked at again when it changes")
    func minutes() {
        let event = Fixtures.event("a", from: start)
        #expect(schedule([event], minutesBefore: 12.5).nextCheck == start - 12 * 60)
        #expect(schedule([event], minutesBefore: 12).nextCheck == start - 11 * 60)
        #expect(schedule([event], minutesBefore: -10).nextCheck == start + 11 * 60)
        #expect(schedule([], minutesBefore: 0).nextCheck == start + 12 * 3600)
    }
}

import Foundation
import IKonaDomain
import Testing

@Suite("CalendarAgenda")
struct CalendarAgendaTests {
    private typealias Fixtures = CalendarFixtures
    private let now = Fixtures.date(24, 9)

    private func agenda(_ events: [CalendarEvent], now: Date? = nil) -> CalendarAgenda {
        let calendar = Fixtures.calendar()
        return CalendarAgenda(events: events, month: CalendarMonth(containing: self.now, calendar: calendar),
                              now: now ?? self.now, calendar: calendar)
    }

    @Test("a day lists all-day events first, then by start")
    func order() {
        let agenda = agenda([
            Fixtures.event("late", from: Fixtures.date(24, 15)), Fixtures.event("early", from: Fixtures.date(24, 8)),
            Fixtures.event("day", from: Fixtures.date(24), minutes: 24 * 60, isAllDay: true),
        ])
        #expect(agenda.events(on: Fixtures.date(24)).map(\.title) == ["day", "early", "late"])
        #expect(agenda.events(on: Fixtures.date(25)).isEmpty)
    }

    @Test("an event over several days is on each, within the month")
    func severalDays() {
        let trip = Fixtures.event("trip", from: Fixtures.date(29, month: 11), minutes: 4 * 24 * 60, isAllDay: true)
        let agenda = agenda([trip])
        #expect(agenda.month.days.map(\.date).filter { !agenda.events(on: $0).isEmpty } == [Fixtures.date(1), Fixtures.date(2)])
    }

    @Test("an event that ends as the month begins is not in it; one without a length is on its day")
    func monthEdges() {
        let evening = Fixtures.event("evening", from: Fixtures.date(30, 23, month: 11), minutes: 60)
        let reminder = Fixtures.event("reminder", from: Fixtures.date(1), minutes: 0)
        #expect(agenda([evening, reminder]).events(on: Fixtures.date(1)) == [reminder])
    }

    @Test("dots are the day's different colours, three at most")
    func colors() {
        let colors = [0, 0.2, 0.2, 0.4, 0.6].map { CalendarColor(red: $0, green: 0, blue: 0) }
        let agenda = agenda(colors.enumerated().map { index, color in
            Fixtures.event("\(index)", from: Fixtures.date(24, 10 + index), color: color)
        })
        #expect(agenda.colors(on: Fixtures.date(24)) == [colors[0], colors[1], colors[3]])
    }

    @Test("today's notice is the next event, then one that lasts all day, then that the day is done")
    func todaysNotice() {
        let day = Fixtures.date(24)
        let timed = [Fixtures.event("a", from: Fixtures.date(24, 9, 30)), Fixtures.event("b", from: Fixtures.date(24, 14))]
        let holiday = Fixtures.event("holiday", from: day, minutes: 24 * 60, isAllDay: true)
        #expect(agenda(timed + [holiday]).notice(selected: day)?.event == timed[0])
        #expect(agenda(timed, now: Fixtures.date(24, 9, 45)).notice(selected: day)?.event == timed[0])
        #expect(agenda(timed, now: Fixtures.date(24, 11)).notice(selected: day)?.event == timed[1])
        #expect(agenda(timed + [holiday], now: Fixtures.date(24, 20)).notice(selected: day)
            == .init(day: day, event: holiday, isFinished: false))
        #expect(agenda(timed, now: Fixtures.date(24, 20)).notice(selected: day) == .init(day: day, event: nil, isFinished: true))
        #expect(agenda([]).notice(selected: day) == .init(day: day, event: nil, isFinished: false))
    }

    @Test("another day's notice is its first event; without a picked day it is the month's first one")
    func otherNotices() {
        let events = [Fixtures.event("late", from: Fixtures.date(20, 15)), Fixtures.event("early", from: Fixtures.date(20, 8)),
                      Fixtures.event("other", from: Fixtures.date(26, 8))]
        let agenda = agenda(events)
        #expect(agenda.notice(selected: Fixtures.date(26))?.event == events[2])
        #expect(agenda.notice(selected: Fixtures.date(3)) == .init(day: Fixtures.date(3), event: nil, isFinished: false))
        #expect(agenda.notice(selected: nil) == .init(day: Fixtures.date(20), event: events[1], isFinished: false, moreCount: 1))
        #expect(self.agenda([]).notice(selected: nil) == nil)
    }

    @Test("the next event takes over from one that is on 15 minutes before it starts, and keeps the notice")
    func handover() {
        let day = Fixtures.date(24)
        let long = Fixtures.event("long", from: Fixtures.date(24, 9), minutes: 180)
        let short = Fixtures.event("short", from: Fixtures.date(24, 10), minutes: 30)
        func shown(_ hour: Int, _ minute: Int) -> CalendarEvent? {
            agenda([long, short], now: Fixtures.date(24, hour, minute)).notice(selected: day)?.event
        }
        #expect(shown(9, 44) == long)
        #expect(shown(9, 45) == short)
        #expect(shown(10, 5) == short)
        #expect(shown(10, 30) == long)
    }

    @Test("something that lasts for days does not hide the day's appointments")
    func longEvent() {
        let trip = Fixtures.event("trip", from: Fixtures.date(23, 8), minutes: 3 * 24 * 60)
        let meeting = Fixtures.event("meeting", from: Fixtures.date(24, 14))
        #expect(agenda([trip, meeting]).notice(selected: Fixtures.date(24))?.event == meeting)
        #expect(agenda([trip]).notice(selected: Fixtures.date(24))?.event == trip)
    }

    @Test("a notice counts the day's other events, today only those that are not over")
    func moreCount() {
        let holiday = Fixtures.event("holiday", from: Fixtures.date(24), minutes: 24 * 60, isAllDay: true)
        let list = [holiday] + [8, 11, 14].map { Fixtures.event("\($0)", from: Fixtures.date(24, $0), minutes: 30) }
        func count(at hour: Int) -> Int? { agenda(list, now: Fixtures.date(24, hour)).notice(selected: Fixtures.date(24))?.moreCount }
        #expect(count(at: 9) == 2)
        #expect(count(at: 12) == 1)
        #expect(count(at: 20) == 0)
        #expect(agenda(list, now: Fixtures.date(20)).notice(selected: Fixtures.date(24))?.moreCount == 3)
        #expect(agenda([]).notice(selected: Fixtures.date(24))?.moreCount == 0)
    }
}

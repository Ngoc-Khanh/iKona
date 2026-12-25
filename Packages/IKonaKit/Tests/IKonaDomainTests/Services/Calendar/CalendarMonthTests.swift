import Foundation
import IKonaDomain
import Testing

@Suite("CalendarMonth")
struct CalendarMonthTests {
    private typealias Fixtures = CalendarFixtures

    @Test("December 2026 starts on a Tuesday, in weeks from Monday")
    func mondayWeeks() {
        let month = CalendarMonth(containing: Fixtures.date(24), calendar: Fixtures.calendar())
        #expect(month.weekdays == [2, 3, 4, 5, 6, 7, 1])
        #expect(month.weeks.count == 5)
        #expect(month.weeks[0].map { $0?.number } == [nil, 1, 2, 3, 4, 5, 6])
        #expect(month.weeks[4].map { $0?.number } == [28, 29, 30, 31, nil, nil, nil])
        #expect(month.weeks[0].compactMap { $0?.isWeekend } == [false, false, false, false, true, true])
    }

    @Test("weeks follow the region's first day, up to six rows")
    func sundayWeeks() {
        let month = CalendarMonth(containing: Fixtures.date(3, month: 8), calendar: Fixtures.calendar(firstWeekday: 1))
        #expect(month.weekdays.first == 1)
        #expect(month.weeks.count == 6)
        #expect(month.weeks[5].map { $0?.number } == [30, 31, nil, nil, nil, nil, nil])
    }

    @Test("moving crosses a year and keeps every day over a clock change")
    func moves() {
        let calendar = Fixtures.calendar()
        let month = CalendarMonth(containing: Fixtures.date(24), calendar: calendar)
        #expect(calendar.component(.year, from: month.moved(by: 1, calendar: calendar).start) == 2027)
        #expect(!month.contains(month.interval.end))

        let berlin = Fixtures.calendar("Europe/Berlin")
        let march = CalendarMonth(containing: Fixtures.date(10, month: 3, zone: "Europe/Berlin"), calendar: berlin)
        #expect(march.days.map(\.number) == Array(1...31))
    }
}

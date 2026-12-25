import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("CalendarFormat")
struct CalendarFormatTests {
    private func calendar(_ locale: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: locale)
        return calendar
    }

    private func date(_ day: Int, _ hour: Int = 0, month: Int = 12, year: Int = 2026) -> Date {
        calendar("en_US").date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
    }

    @Test("a month is named, and numbered with its year outside this one")
    func month() {
        let vietnamese = calendar("vi_VN")
        #expect(CalendarFormat.monthTitle(date(1), now: date(24), calendar: vietnamese) == "Tháng 12")
        #expect(CalendarFormat.monthTitle(date(1), now: date(24), calendar: calendar("en_US")) == "December")
        #expect(CalendarFormat.monthTitle(date(1, month: 1, year: 2027), now: date(24), calendar: vietnamese) == "1/2027")
    }

    @Test("a day is its weekday, then its date in the region's order")
    func day() {
        #expect(CalendarFormat.weekday(date(24), calendar: calendar("vi_VN")) == "Thứ Năm")
        #expect(CalendarFormat.date(date(24), calendar: calendar("vi_VN")) == "24 tháng 12")
        #expect(CalendarFormat.date(date(24), calendar: calendar("en_US")) == "December 24")
    }

    private func event(_ start: Date, hours: Double, isAllDay: Bool = false) -> CalendarEvent {
        CalendarEvent(itemID: "event", calendarID: "work", title: "Event", start: start, end: start + hours * 3600, isAllDay: isAllDay,
                      color: .init(red: 0, green: 0, blue: 1))
    }

    private func detail(_ event: CalendarEvent, on day: Int = 24, now: Date) -> String {
        CalendarFormat.cardDetail(event, on: date(day), now: now, calendar: calendar("vi_VN"))
    }

    @Test("the card counts down to an event of today within the hour, and gives the time of any other")
    func cardDetail() {
        let meeting = event(date(24, 14), hours: 1)
        let soon = detail(meeting, now: date(24, 14) - 45 * 60)
        #expect(soon.hasPrefix("14:00 · ") && soon.contains("45"))
        let ongoing = detail(meeting, now: date(24, 14) + 40 * 60)
        #expect(ongoing.contains("20") && !ongoing.contains("14:00"))
        #expect(detail(meeting, now: date(24, 9)) == "14:00 – 15:00")
        #expect(detail(meeting, now: date(23, 23)) == "14:00 – 15:00")
        let holiday = detail(event(date(24), hours: 24, isAllDay: true), now: date(24, 9))
        #expect(!holiday.contains(":"))
        #expect(detail(event(date(23, 8), hours: 72), now: date(24, 9)) == holiday)
    }

    @Test("the list gives an event's start, or its end when it began on an earlier day")
    func listTime() {
        let night = event(date(23, 22), hours: 8)
        #expect(CalendarFormat.listTime(night, on: date(23), calendar: calendar("vi_VN")) == "22:00")
        #expect(CalendarFormat.listTime(night, on: date(24), calendar: calendar("vi_VN")) == "– 06:00")
    }

    @Test("times follow the region's clock")
    func time() {
        #expect(CalendarFormat.time(date(24, 14), calendar: calendar("vi_VN")) == "14:00")
        #expect(CalendarFormat.time(date(24, 14), calendar: calendar("en_US")).hasPrefix("2:00"))
    }

    @Test("an alert names the place when there is one")
    func alert() {
        let event = CalendarPreviewSupport.event(in: 5)
        #expect(CalendarFormat.alertDetail(event, now: .now).hasSuffix(" · Meeting room 4"))
    }

    @Test("dark colours are lightened until they can be read on black, others stay")
    func legibleColour() {
        let navy = CalendarColor(red: 0.05, green: 0.05, blue: 0.4).legible
        #expect(abs(navy.luminance - CalendarColor.legibleLuminance) < 0.01)
        #expect(navy.blue > navy.red)
        let yellow = CalendarColor(red: 1, green: 0.8, blue: 0)
        #expect(yellow.legible == yellow)
    }

    @Test("the card's second line can be read on its fill, whatever the event's colour")
    func cardColours() {
        let steps = stride(from: 0.0, through: 1, by: 0.25)
        for red in steps {
            for green in steps {
                for blue in steps {
                    let color = CalendarColor(red: red, green: green, blue: blue)
                    #expect((color.cardText.luminance + 0.05) / (color.cardFill.luminance + 0.05) >= 4.5)
                }
            }
        }
    }
}

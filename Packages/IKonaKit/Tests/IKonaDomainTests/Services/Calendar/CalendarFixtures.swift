import Foundation
import IKonaDomain

enum CalendarFixtures {
    static let red = CalendarColor(red: 1, green: 0, blue: 0)

    static func calendar(_ zone: String = "Asia/Ho_Chi_Minh", firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    static func date(_ day: Int, _ hour: Int = 0, _ minute: Int = 0, month: Int = 12,
                     zone: String = "Asia/Ho_Chi_Minh") -> Date {
        calendar(zone).date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    static func event(_ title: String, from start: Date, minutes: Double = 30, isAllDay: Bool = false,
                      color: CalendarColor = red, call: String? = nil) -> CalendarEvent {
        CalendarEvent(itemID: title, calendarID: "work", title: title, start: start, end: start + minutes * 60,
                      isAllDay: isAllDay, color: color, callURL: call.flatMap(URL.init))
    }
}

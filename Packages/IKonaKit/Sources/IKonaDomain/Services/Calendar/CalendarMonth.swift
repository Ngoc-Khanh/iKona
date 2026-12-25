import Foundation

/// A month as rows of seven days, from the first weekday of the user's calendar.
public struct CalendarMonth: Sendable, Equatable {
    public struct Day: Sendable, Equatable, Identifiable {
        /// The day's first moment.
        public let date: Date
        public let number: Int
        public let isWeekend: Bool
        public var id: Date { date }
    }

    public let interval: DateInterval
    /// `nil` where a row reaches into another month.
    public let weeks: [[Day?]]
    /// `Calendar` weekday numbers (1 is Sunday) in column order.
    public let weekdays: [Int]

    public var start: Date { interval.start }
    public var days: [Day] { weeks.joined().compactMap { $0 } }

    public init(containing date: Date, calendar: Calendar) {
        let interval = calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
        let weekdays = (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
        var cells: [Day?] = []
        var day = interval.start
        while day < interval.end {
            let weekday = calendar.component(.weekday, from: day)
            if cells.isEmpty { cells = Array(repeating: nil, count: weekdays.firstIndex(of: weekday) ?? 0) }
            cells.append(Day(date: day, number: calendar.component(.day, from: day), isWeekend: calendar.isDateInWeekend(day)))
            // The day after, not 24 hours later: a clock change makes some days shorter.
            guard let next = calendar.date(byAdding: .day, value: 1, to: day).map(calendar.startOfDay), next > day else { break }
            day = next
        }
        cells += Array(repeating: nil, count: (7 - cells.count % 7) % 7)
        self.interval = interval
        self.weekdays = weekdays
        weeks = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }

    public func moved(by months: Int, calendar: Calendar) -> CalendarMonth {
        CalendarMonth(containing: calendar.date(byAdding: .month, value: months, to: start) ?? start, calendar: calendar)
    }

    public func contains(_ date: Date) -> Bool { !(date < interval.start) && date < interval.end }
}

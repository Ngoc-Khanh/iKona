import IKonaDomain
import SwiftUI

/// The month: a day is a button, with up to three dots in the colours of its events.
struct CalendarMonthGrid: View {
    enum Metrics {
        static let columnWidth: CGFloat = 22
        static let headerHeight: CGFloat = 13
        static let width = columnWidth * 7
        /// The circle behind the picked day, at the top of its cell.
        static let markSize: CGFloat = 17
        static func rowHeight(rows: Int) -> CGFloat { rows > 5 ? 19 : 23 }
    }

    @State var viewModel: CalendarPageViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let month = viewModel.month
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(month.weekdays, id: \.self) { weekday in
                    Text(verbatim: viewModel.calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                        .frame(width: Metrics.columnWidth)
                }
            }
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(.white.opacity(0.55))
            .frame(height: Metrics.headerHeight)
            .accessibilityHidden(true)
            ZStack(alignment: .top) {
                CalendarMonthDays(
                    month: month, agenda: viewModel.agenda, today: viewModel.today, selectedDay: viewModel.selectedDay,
                    isMoving: viewModel.isMoving, calendar: viewModel.calendar, select: viewModel.select
                )
                .id(month.start)
                .transition(CalendarDriftTransition(viewModel: viewModel, drift: .calendarMonth, axis: .horizontal,
                                                    reduceMotion: reduceMotion))
            }
            .animation(viewModel.changeAnimation(.calendarMonth, reduceMotion: reduceMotion), value: month.start)
        }
    }
}

/// The days of one month. It holds what it shows, so a month that leaves does not turn into the one that comes.
private struct CalendarMonthDays: View {
    private typealias Metrics = CalendarMonthGrid.Metrics

    let month: CalendarMonth
    let agenda: CalendarAgenda
    let today: Date
    let selectedDay: Date?
    /// Whether a newly picked day is marked with a motion, or at once.
    let isMoving: Bool
    let calendar: Calendar
    let select: (Date) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let rowHeight = Metrics.rowHeight(rows: month.weeks.count)
        VStack(spacing: 0) {
            ForEach(month.weeks.indices, id: \.self) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        if let day = month.weeks[week][column] {
                            cell(day)
                        } else {
                            Color.clear.accessibilityHidden(true)
                        }
                    }
                }
                .frame(width: Metrics.width, height: rowHeight)
            }
        }
        .animation(isMoving ? IslandAnimation.selection(reduceMotion: reduceMotion) : nil, value: selectedDay)
    }

    /// Every day has its own mark, so the new one grows in place while the old one shrinks.
    private func mark(isToday: Bool, isSelected: Bool) -> some View {
        Circle().fill(isToday ? CalendarPalette.todayFill : .white.opacity(0.24))
            .frame(width: Metrics.markSize, height: Metrics.markSize)
            .scaleEffect(isSelected || reduceMotion ? 1 : IslandAnimation.selectionMarkScale)
            .opacity(isSelected ? 1 : 0)
    }

    private func number(_ day: CalendarMonth.Day, weight: Font.Weight, color: Color) -> some View {
        Text(verbatim: "\(day.number)")
            .font(.system(size: 11, weight: weight).monospacedDigit())
            .foregroundStyle(color)
    }

    private func cell(_ day: CalendarMonth.Day) -> some View {
        let isToday = day.date == today
        let isSelected = day.date == selectedDay
        return Button { select(day.date) } label: {
            // Two numbers fade into each other: a weight cannot change smoothly.
            ZStack {
                number(day, weight: isToday ? .bold : .medium,
                       color: isToday ? CalendarPalette.today : .white.opacity(day.isWeekend ? 0.68 : 1))
                    .opacity(isSelected ? 0 : 1)
                number(day, weight: isToday ? .bold : .semibold, color: .white)
                    .opacity(isSelected ? 1 : 0)
            }
            .frame(width: Metrics.markSize, height: Metrics.markSize)
        }
        .buttonStyle(CalendarDayButtonStyle(colors: agenda.colors(on: day.date), isSelected: isSelected))
        .background(alignment: .top) { mark(isToday: isToday, isSelected: isSelected) }
        .accessibilityLabel(Text(verbatim: CalendarFormat.fullDate(day.date, calendar: calendar)))
        .accessibilityValue(Text("Events: \(agenda.events(on: day.date).count)", bundle: .module))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A day fills its cell; the press and the highlight are the number's alone, above the dots of its events. A
/// picked day needs no dots: its event is named beside the month.
private struct CalendarDayButtonStyle: ButtonStyle {
    let colors: [CalendarColor]
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        Day(configuration: configuration, colors: colors, isSelected: isSelected)
    }

    private struct Day: View {
        let configuration: Configuration
        let colors: [CalendarColor]
        let isSelected: Bool
        @State private var isHovering = false

        var body: some View {
            VStack(spacing: 0) {
                configuration.label
                    .modifier(IslandPressEffect(isPressed: configuration.isPressed))
                    .background {
                        IslandButtonHighlight(shape: Circle(), isHovering: isHovering, isPressed: configuration.isPressed)
                    }
                HStack(spacing: 2) {
                    ForEach(colors, id: \.self) { color in
                        Circle().fill(color.color).frame(width: 3, height: 3)
                    }
                }
                .frame(height: 3)
                .opacity(isSelected ? 0 : 1)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onIslandButtonHover { isHovering = $0 }
        }
    }
}

#if DEBUG
#Preview("Month") {
    let viewModel = CalendarPreviewSupport.pageViewModel()
    CalendarMonthGrid(viewModel: viewModel)
        .padding()
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

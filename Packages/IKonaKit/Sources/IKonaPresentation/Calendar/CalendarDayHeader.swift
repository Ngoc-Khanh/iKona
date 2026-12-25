import SwiftUI

/// A day by its name and date. The date is the page's largest text until it folds into the line above, to make
/// room for the day's events.
struct CalendarDayHeader: View {
    /// Room for the button beside the folded date.
    private static let foldedTrailing: CGFloat = 20

    let day: Date
    let isToday: Bool
    let isFolded: Bool
    let isMoving: Bool
    let calendar: Calendar

    private var date: String { CalendarFormat.date(day, calendar: calendar) }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 0) {
                Text(verbatim: CalendarFormat.weekday(day, calendar: calendar))
                    .foregroundStyle(isToday ? CalendarPalette.today : .white.opacity(0.65))
                    .layoutPriority(1)
                Text(verbatim: ", \(date)")
                    .foregroundStyle(.white.opacity(0.65))
                    .minimumScaleFactor(0.8)
                    .modifier(CalendarFold(isShown: isFolded, offset: CGSize(width: -6, height: 0), isMoving: isMoving))
            }
            .font(.system(size: 12, weight: .semibold).monospacedDigit())
            .padding(.trailing, Self.foldedTrailing)
            Text(verbatim: date)
                .font(.system(size: 22, weight: .semibold).monospacedDigit())
                .tracking(-0.3)
                .minimumScaleFactor(0.7)
                .modifier(CalendarFold(isShown: !isFolded, offset: CGSize(width: 0, height: -IslandDrift.calendarDateFold.leaving.distance),
                                       isMoving: isMoving))
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A piece of the day that comes and goes in place as the day's events open and fold.
struct CalendarFold: ViewModifier {
    let isShown: Bool
    /// Where it is while hidden.
    let offset: CGSize
    let isMoving: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let side = isShown ? IslandDrift.calendarDateFold.entering : IslandDrift.calendarDateFold.leaving
        content
            .blur(radius: isShown || reduceMotion ? 0 : side.blurRadius)
            .opacity(isShown ? 1 : 0)
            .modifier(CalendarDriftOffset(offset: isShown || reduceMotion ? .zero : offset))
            .animation(isMoving ? side.animation(reduceMotion: reduceMotion) : nil, value: isShown)
            .accessibilityHidden(!isShown)
    }
}

#if DEBUG
#Preview("Day header") {
    let today = Calendar.current.startOfDay(for: .now)
    VStack(spacing: 20) {
        ForEach([false, true], id: \.self) { isFolded in
            CalendarDayHeader(day: today, isToday: !isFolded, isFolded: isFolded, isMoving: false, calendar: .current)
        }
    }
    .foregroundStyle(.white)
    .frame(width: 172)
    .padding()
    .background(.black)
}
#endif

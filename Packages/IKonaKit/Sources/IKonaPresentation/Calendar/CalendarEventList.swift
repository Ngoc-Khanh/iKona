import IKonaDomain
import SwiftUI

/// All events of a day, one line each; a click opens one in Calendar.
struct CalendarEventList: View {
    private enum Metrics {
        static let rowHeight: CGFloat = 22
        static let inset: CGFloat = 5
        static let topFade: CGFloat = 7
        static let bottomFade: CGFloat = 16
        static let pastOpacity = 0.45
    }

    /// Leaves the folded date free and cuts the fifth row, so a longer list shows that it goes on.
    static let maximumHeight: CGFloat = 106

    static func height(count: Int) -> CGFloat { min(fullHeight(count: count), maximumHeight) }

    private static func fullHeight(count: Int) -> CGFloat { CGFloat(count) * Metrics.rowHeight + 2 * Metrics.inset }

    let day: Date
    let events: [CalendarEvent]
    /// The one a long list opens at.
    let next: CalendarEvent.ID?
    let now: Date
    let isToday: Bool
    let calendar: Calendar
    let open: (CalendarEvent) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var scrolls: Bool { Self.fullHeight(count: events.count) > Self.maximumHeight }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) { ForEach(events) { row($0) } }
                    .padding(.horizontal, 4)
            }
            .contentMargins(.vertical, Metrics.inset, for: .scrollContent)
            .scrollIndicators(.never)
            .scrollBounceBehavior(.basedOnSize)
            .onAppear { if scrolls, let next { proxy.scrollTo(next, anchor: .top) } }
        }
        .frame(height: Self.height(count: events.count))
        .mask { edges }
    }

    private func row(_ event: CalendarEvent) -> some View {
        let isOver = isToday && event.isPast(at: now)
        return Button { open(event) } label: {
            HStack(spacing: 6) {
                Circle().fill(event.color.color).frame(width: 6, height: 6)
                Text(verbatim: event.title)
                    .font(.system(size: 12, weight: .medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: CalendarFormat.listTime(event, on: day, calendar: calendar))
                    .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.65))
                    .fixedSize()
            }
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(height: Metrics.rowHeight)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(IslandPressButtonStyle(scale: IslandPressButtonStyle.rowScale, anchor: .leading, highlightRadius: Metrics.rowHeight / 2))
        .accessibilityHint(Text("Open in Calendar", bundle: .module))
        .opacity(isOver ? Metrics.pastOpacity : 1)
        .animation(IslandAnimation.calendarCardColor(reduceMotion: reduceMotion), value: isOver)
    }

    /// Rows dissolve at the card's edges only when there are more of them.
    private var edges: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [scrolls ? .clear : .black, .black], startPoint: .top, endPoint: .bottom).frame(height: Metrics.topFade)
            Color.black
            LinearGradient(colors: [.black, scrolls ? .clear : .black], startPoint: .top, endPoint: .bottom).frame(height: Metrics.bottomFade)
        }
    }
}

#if DEBUG
#Preview("Event list") {
    let today = Calendar.current.startOfDay(for: .now)
    HStack(alignment: .bottom) {
        ForEach([3, 7], id: \.self) { count in
            CalendarEventList(
                day: today, events: (0..<count).map { CalendarPreviewSupport.event("Event \($0 + 1)", in: Double($0 * 60 - 90)) },
                next: nil, now: .now, isToday: true, calendar: .current, open: { _ in }
            )
            .frame(width: 184)
            .background(CalendarPalette.listFill, in: .rect(cornerRadius: 20))
        }
    }
    .foregroundStyle(.white)
    .padding()
    .background(.black)
}
#endif

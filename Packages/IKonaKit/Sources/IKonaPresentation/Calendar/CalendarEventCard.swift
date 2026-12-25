import IKonaDomain
import SwiftUI

/// The day's event on a card in its colour. A click opens the event in Calendar, or on a day with several the
/// list of them all, which the same card grows into from its bottom edge.
struct CalendarEventCard: View {
    static let leading: CGFloat = 12
    static let height: CGFloat = 49
    private static let pressedScale: CGFloat = 0.96
    /// The middle of the closed card within the room for the list.
    private static let pressAnchor = UnitPoint(x: 0.5, y: 1 - height / 2 / CalendarEventList.maximumHeight)

    private enum ContentID: Hashable {
        case event(Date, CalendarEvent.ID)
        case list(Date)
    }

    let viewModel: CalendarPageViewModel
    let notice: CalendarAgenda.Notice
    /// All events of the day.
    let events: [CalendarEvent]
    let isListing: Bool
    @State private var isPressed = false
    @State private var isHovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shape: CalendarCardShape {
        CalendarCardShape(height: isListing ? CalendarEventList.height(count: events.count) : Self.height)
    }
    private var fill: Color { isListing ? CalendarPalette.listFill : notice.event?.color.cardFill.color ?? .clear }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            // The room never changes, only the shape in it: a card that changed its own size would leave the
            // bottom edge on the way.
            .frame(height: CalendarEventList.maximumHeight, alignment: .bottom)
            .background { shape.fill(fill) }
            .overlay {
                IslandButtonHighlight(shape: shape, isHovering: isHovering && !isListing, isPressed: isPressed, hoverOpacity: 0.08)
                    .allowsHitTesting(false)
            }
            .clipShape(shape)
            .contentShape(shape)
            .animation(viewModel.isMoving ? IslandAnimation.calendarCardSize(reduceMotion: reduceMotion) : nil, value: shape.height)
            .animation(viewModel.isMoving ? IslandAnimation.calendarCardColor(reduceMotion: reduceMotion) : nil, value: fill)
            .scaleEffect(isPressed && !reduceMotion ? Self.pressedScale : 1, anchor: Self.pressAnchor)
            .animation(IslandAnimation.press(reduceMotion: reduceMotion), value: isPressed)
            .onIslandButtonHover { isHovering = $0 }
    }

    private var content: some View {
        ZStack(alignment: .bottomLeading) {
            if isListing {
                CalendarEventList(day: notice.day, events: events, next: notice.event?.id, now: viewModel.now,
                                  isToday: notice.day == viewModel.today, calendar: viewModel.calendar, open: open)
                    .id(ContentID.list(notice.day))
                    .transition(transition)
            } else if let event = notice.event {
                Button { if events.count > 1 { viewModel.setListOpen(true) } else { open(event) } } label: {
                    CalendarEventLabel(event: event, detail: detail(event), moreCount: notice.moreCount, isMoving: viewModel.isMoving)
                }
                .buttonStyle(CardButtonStyle(isPressed: $isPressed))
                .accessibilityHint(events.count > 1 ? Text("Show the day's events", bundle: .module) : Text("Open in Calendar", bundle: .module))
                .id(ContentID.event(notice.day, event.id))
                .transition(transition)
            }
        }
        .animation(viewModel.changeAnimation(.calendarCardText, reduceMotion: reduceMotion), value: contentID)
    }

    private var contentID: ContentID? {
        isListing ? .list(notice.day) : notice.event.map { .event(notice.day, $0.id) }
    }

    private var transition: CalendarDriftTransition {
        CalendarDriftTransition(viewModel: viewModel, drift: .calendarCardText, axis: .vertical, reduceMotion: reduceMotion)
    }

    private func detail(_ event: CalendarEvent) -> String {
        CalendarFormat.cardDetail(event, on: notice.day, now: viewModel.now, calendar: viewModel.calendar)
    }

    private func open(_ event: CalendarEvent) { Task { await viewModel.open(.event(event)) } }
}

/// The card at the bottom of its room. Its corners are concentric with the island's.
nonisolated struct CalendarCardShape: Shape {
    var height: CGFloat

    var animatableData: CGFloat {
        get { height }
        set { height = newValue }
    }

    func path(in rect: CGRect) -> Path {
        Path(roundedRect: CGRect(x: rect.minX, y: rect.maxY - height, width: rect.width, height: height),
             cornerRadius: 20, style: .continuous)
    }
}

/// Leaves the press to the card, which shrinks as a whole.
private struct CardButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { isPressed = $1 }
            .onDisappear { isPressed = false }
    }
}

private struct CalendarEventLabel: View {
    let event: CalendarEvent
    let detail: String
    let moreCount: Int
    let isMoving: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: event.title).font(.system(size: 13, weight: .semibold))
            HStack(spacing: 8) {
                Text(verbatim: detail)
                    .foregroundStyle(event.color.cardText.color)
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                Spacer(minLength: 0)
                if moreCount > 0 {
                    Text(verbatim: "+\(moreCount)")
                        .foregroundStyle(.white.opacity(0.65))
                        .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                        .fixedSize()
                }
            }
            .font(.system(size: 12, weight: .medium).monospacedDigit())
            .animation(minutes, value: detail)
            .animation(minutes, value: moreCount)
        }
        .lineLimit(1)
        .padding(.leading, CalendarEventCard.leading)
        .padding(.trailing, 14)
        .frame(height: CalendarEventCard.height)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var minutes: Animation? { isMoving ? IslandAnimation.calendarMinutes(reduceMotion: reduceMotion) : nil }
}

#if DEBUG
#Preview("Event card") {
    let today = Calendar.current.startOfDay(for: .now)
    let events = [CalendarPreviewSupport.event(in: 12), CalendarPreviewSupport.event("Quarterly planning with the whole team", in: 90)]
    VStack {
        ForEach([false, true], id: \.self) { isListing in
            CalendarEventCard(viewModel: CalendarPreviewSupport.pageViewModel(),
                              notice: .init(day: today, event: events[0], isFinished: false, moreCount: 1),
                              events: events, isListing: isListing)
        }
    }
    .foregroundStyle(.white)
    .frame(width: 184)
    .padding()
    .background(.black)
}
#endif

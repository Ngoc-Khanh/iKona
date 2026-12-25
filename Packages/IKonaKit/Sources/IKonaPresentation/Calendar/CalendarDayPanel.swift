import IKonaDomain
import SwiftUI

/// The day the page is about, and its events in a card at the bottom that opens into the day's list.
struct CalendarDayPanel: View {
    private enum Metrics {
        /// Puts the day on the line of the weekday initials.
        static let top: CGFloat = 1
        static let foldSize: CGFloat = 24
        /// Lines the text of a day without events up with a card's second line.
        static let noEventsBottom: CGFloat = 3
    }

    private struct NoEventsID: Hashable {
        let day: Date?
        let isFinished: Bool
    }

    let viewModel: CalendarPageViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var notice: CalendarAgenda.Notice? { viewModel.notice }
    private var hasCard: Bool { notice?.event != nil || viewModel.isListing }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            header
            events
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .overlay(alignment: .topTrailing) { foldButton }
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            if let notice {
                CalendarDayHeader(day: notice.day, isToday: notice.day == viewModel.today, isFolded: viewModel.isListing,
                                  isMoving: viewModel.isMoving, calendar: viewModel.calendar)
                    .id(notice.day)
                    .transition(transition(.calendarDayTitle))
            }
        }
        .padding(.leading, CalendarEventCard.leading)
        .padding(.top, Metrics.top)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .mask(NotchEdgeMask())
        .animation(viewModel.changeAnimation(.calendarDayTitle, reduceMotion: reduceMotion), value: notice?.day)
        .allowsHitTesting(false)
    }

    private var events: some View {
        ZStack(alignment: .bottomLeading) {
            if let notice, hasCard {
                CalendarEventCard(viewModel: viewModel, notice: notice, events: viewModel.dayEvents, isListing: viewModel.isListing)
                    .transition(transition(.calendarCard))
            } else {
                noEvents
                    .id(NoEventsID(day: notice?.day, isFinished: notice?.isFinished == true))
                    .transition(transition(.calendarNoEvents))
            }
        }
        .animation(viewModel.changeAnimation(.calendarNoEvents, reduceMotion: reduceMotion), value: hasCard ? nil : notice?.day)
        .animation(viewModel.changeAnimation(.calendarNoEvents, reduceMotion: reduceMotion), value: hasCard)
    }

    private var noEvents: some View {
        Text(notice?.isFinished == true ? "Done for today" : "No events", bundle: .module)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white.opacity(0.55))
            .lineLimit(1)
            .padding(.leading, CalendarEventCard.leading)
            .padding(.bottom, Metrics.noEventsBottom)
    }

    /// Stays while the day beside it changes.
    private var foldButton: some View {
        Button { viewModel.setListOpen(false) } label: {
            Image(systemName: "chevron.down")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: Metrics.foldSize, height: Metrics.foldSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(IslandPressButtonStyle(highlightRadius: 7))
        .accessibilityLabel(Text("Hide the day's events", bundle: .module))
        .modifier(CalendarFold(isShown: viewModel.isListing, offset: .zero, isMoving: viewModel.isMoving))
        .allowsHitTesting(viewModel.isListing)
        // Centred on the weekday's line.
        .offset(x: 4, y: -4)
    }

    private func transition(_ drift: IslandDrift) -> CalendarDriftTransition {
        CalendarDriftTransition(viewModel: viewModel, drift: drift, axis: .vertical, reduceMotion: reduceMotion)
    }
}

/// The day stands right below the notch, so the one that leaves upwards dissolves at that edge, never under it.
private struct NotchEdgeMask: View {
    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 2)
            Color.black
        }
        // Room for the blur at the sides.
        .padding(.horizontal, -12)
    }
}

#if DEBUG
#Preview("Day panel") {
    let model = CalendarPreviewSupport.pageViewModel()
    CalendarDayPanel(viewModel: model)
        .frame(width: 184, height: 128)
        .padding()
        .background(.black)
        .task { await model.observe() }
}
#endif

import IKonaDomain
import SwiftUI

/// The expanded calendar: the month and its controls beside the notch, the month's days and one
/// day with its events below.
struct CalendarPageView: View {
    private enum Metrics {
        /// The expanded island below the notch; what is left on top is the row beside it.
        static let bodyHeight: CGFloat = 140
        static let minimumTopRow: CGFloat = 38
        static let leading: CGFloat = 18
        /// Ends short of the notch.
        static let titleWidth: CGFloat = 57
        static let dayLeading: CGFloat = 184
        /// The event card's distance to the island's edges.
        static let dayInset: CGFloat = 12
    }

    private struct Observation: Equatable {
        let isVisible: Bool
        let month: Date
    }

    @State var viewModel: CalendarPageViewModel
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.islandOpening) private var opening
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let topRow = max(Metrics.minimumTopRow, geometry.size.height - Metrics.bodyHeight)
            ZStack(alignment: .topLeading) {
                controls.frame(height: topRow)
                CalendarMonthGrid(viewModel: viewModel)
                    .padding(.leading, Metrics.leading)
                    .padding(.top, topRow + 2)
                day
                    .padding(.leading, Metrics.dayLeading)
                    .padding([.trailing, .bottom], Metrics.dayInset)
                    .padding(.top, topRow)
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .foregroundStyle(.white)
        .onChange(of: isVisible, initial: true) { _, isVisible in
            if isVisible { viewModel.appear(opening: opening) }
        }
        // The events are read only while the page is on screen.
        .task(id: Observation(isVisible: isVisible, month: viewModel.month.start)) {
            if isVisible { await viewModel.observe() }
        }
    }

    private var controls: some View {
        HStack(spacing: 0) {
            ZStack {
                Text(verbatim: CalendarFormat.monthTitle(viewModel.month.start, now: viewModel.now, calendar: viewModel.calendar))
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(width: Metrics.titleWidth, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                    .id(viewModel.month.start)
                    .transition(CalendarDriftTransition(viewModel: viewModel, drift: .calendarMonth, axis: .horizontal,
                                                        reduceMotion: reduceMotion))
            }
            .animation(viewModel.changeAnimation(.calendarMonth, reduceMotion: reduceMotion), value: viewModel.month.start)
            Spacer(minLength: 0)
            step(-1, symbol: "chevron.left", label: Text("Previous month", bundle: .module))
            Button { viewModel.showToday(isAnimated: true) } label: {
                Circle().fill(CalendarPalette.today).frame(width: 6, height: 6).controlArea()
            }
            .buttonStyle(IslandPressButtonStyle())
            .accessibilityLabel(Text("Today", bundle: .module))
            step(1, symbol: "chevron.right", label: Text("Next month", bundle: .module))
        }
        .padding(.leading, Metrics.leading)
        .padding(.trailing, 12)
    }

    private func step(_ months: Int, symbol: String, label: Text) -> some View {
        Button { viewModel.moveMonth(by: months) } label: {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white.opacity(0.7))
                .controlArea()
        }
        .buttonStyle(IslandPressButtonStyle(highlightRadius: 7))
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private var day: some View {
        switch viewModel.access {
        case .granted:
            // A new month's day comes once its events are read, so this is never blank between two months.
            if viewModel.isAgendaLoaded { CalendarDayPanel(viewModel: viewModel) }
        case .notDetermined:
            CalendarAccessPrompt(
                text: Text("Allow access to your calendar to see your events here.", bundle: .module),
                button: Text("Allow…", bundle: .module)
            ) { await viewModel.requestAccess() }
        case .denied:
            CalendarAccessPrompt(
                text: Text("iKona can't read your calendar. Allow full access in System Settings.", bundle: .module),
                button: Text("Open Settings", bundle: .module)
            ) { await viewModel.open(.privacySettings) }
        case nil: Color.clear
        }
    }
}

private extension View {
    func controlArea() -> some View { frame(width: 20, height: 24).contentShape(Rectangle()) }
}

/// Takes the day's place until iKona may read events.
private struct CalendarAccessPrompt: View {
    let text: Text
    let button: Text
    let action: () async -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            text
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
            Button { Task { await action() } } label: {
                button
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .frame(height: 26)
                    .background(.white, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(IslandPressButtonStyle())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

#if DEBUG
#Preview("Calendar page") {
    VStack {
        ForEach([CalendarAccess.granted, .notDetermined, .denied], id: \.self) { access in
            CalendarPageView(viewModel: CalendarPreviewSupport.pageViewModel(access: access))
                .frame(width: 380, height: 178)
                .background(.black)
                .environment(\.isIslandContentVisible, true)
        }
    }
    .padding()
}
#endif

import SwiftUI

/// A small calendar sheet with the day's number, the calendar's mark in the compact island and the droplet.
struct CalendarDateTile: View {
    let day: Int
    var scale: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            CalendarPalette.todayFill.frame(height: 4 * scale)
            Text(verbatim: "\(day)")
                .font(.system(size: 9.5 * scale, weight: .bold).monospacedDigit())
                .foregroundStyle(.black)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 17 * scale, height: 17 * scale)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 4.5 * scale, style: .continuous))
    }
}

/// The calendar in the droplet beside an alert.
struct CalendarAsideBadge: View {
    @State var viewModel: CalendarViewModel

    var body: some View {
        CalendarDateTile(day: Calendar.current.component(.day, from: viewModel.upcoming?.now ?? .now), scale: 1.2)
    }
}

#if DEBUG
#Preview("Date tile") {
    HStack(spacing: 12) {
        CalendarDateTile(day: 24)
        CalendarAsideBadge(viewModel: CalendarPreviewSupport.viewModel())
    }
    .padding()
    .background(.black)
}
#endif

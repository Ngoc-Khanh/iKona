import IKonaDomain
import SwiftUI

/// The card that opens shortly before an event: its name, when and where, and a way into its call. On a notch
/// it is anchored to the island's bottom, so it clears a notch of any height; on a pill it is centred.
struct CalendarAlertView: View {
    enum Metrics {
        /// How far the card's island reaches below the notch, and beyond each side of the compact island.
        static let height: CGFloat = 62
        static let sideRoom: CGFloat = 42
    }

    @State var viewModel: CalendarViewModel
    /// The alert this card was made for.
    let activityID: IslandActivity.ID
    let close: () -> Void
    @State private var held: UpcomingEventSnapshot?
    @Environment(\.islandHasNotch) private var hasNotch

    var body: some View {
        let latest = viewModel.upcoming
        ZStack {
            if let snapshot = Self.snapshot(for: activityID, latest: latest, held: held), let event = snapshot.alert {
                CalendarAlertCard(event: event, now: snapshot.now) { link in
                    Task { await viewModel.open(link) }
                    close()
                }
                .padding(.leading, 20)
                .padding(.trailing, 14)
                .padding(.bottom, hasNotch ? 14 : 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: hasNotch ? .bottom : .center)
            }
        }
        .onChange(of: latest, initial: true) { _, latest in
            held = Self.snapshot(for: activityID, latest: latest, held: held)
        }
    }

    /// The card's own event, or the last one it drew: a leaving card must not turn into the one that replaces it.
    static func snapshot(
        for activityID: IslandActivity.ID, latest: UpcomingEventSnapshot?, held: UpcomingEventSnapshot?
    ) -> UpcomingEventSnapshot? {
        if latest?.alertActivityID == activityID { return latest }
        return held?.alertActivityID == activityID ? held : nil
    }
}

struct CalendarAlertCard: View {
    let event: CalendarEvent
    let now: Date
    let open: (CalendarLink) -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button { open(.event(event)) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: event.title)
                        .font(.system(size: 15, weight: .semibold))
                        .frame(height: 19)
                    Text(verbatim: CalendarFormat.alertDetail(event, now: now))
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(height: 17)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(IslandPressButtonStyle.row)
            .accessibilityHint(Text("Open in Calendar", bundle: .module))
            if let url = event.callURL {
                Button { open(.call(url)) } label: {
                    Label { Text("Join", bundle: .module) } icon: { Image(systemName: "video.fill").font(.system(size: 10)) }
                        .labelStyle(.titleAndIcon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.black)
                        .fixedSize()
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background(.white, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(IslandPressButtonStyle())
            } else {
                Text(verbatim: CalendarFormat.time(event.start, calendar: .current))
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .fixedSize()
                    .padding(.trailing, 6)
            }
        }
        .foregroundStyle(.white)
    }
}

#if DEBUG
#Preview("Alert") {
    let viewModel = CalendarPreviewSupport.viewModel(minutes: 5)
    CalendarAlertView(viewModel: viewModel, activityID: "preview", close: {})
        .frame(width: 380, height: 100)
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

import IKonaApplication
import IKonaDomain
import SwiftUI

/// The expanded battery card. On a notch it is anchored to the island's bottom, so it clears a notch of any
/// height; on a pill, with nothing to clear, it is centred.
struct BatteryCardView: View {
    enum Metrics {
        /// How far the card's island reaches below the notch, and beyond each side of the compact island.
        static let height: CGFloat = 62
        static let sideRoom: CGFloat = 32
        static let leadingInset: CGFloat = 20
        static let trailingInset: CGFloat = 14
        static let bottomInset: CGFloat = 12
    }

    @State var viewModel: BatteryViewModel
    /// The battery activity this card was made for.
    let activityID: IslandActivity.ID
    let close: () -> Void
    @State private var held: BatteryNotificationSnapshot?

    @Environment(\.islandHasNotch) private var hasNotch

    var body: some View {
        let latest = viewModel.displayedSnapshot
        ZStack {
            if let snapshot = Self.snapshot(for: activityID, latest: latest, held: held) {
                BatteryAlertCard(kind: snapshot.kind, status: snapshot.status) {
                    Task { await viewModel.openSettings() }
                    close()
                }
                .padding(.leading, Metrics.leadingInset)
                .padding(.trailing, Metrics.trailingInset)
                .padding(.bottom, hasNotch ? Metrics.bottomInset : 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: hasNotch ? .bottom : .center)
            }
        }
        .onChange(of: latest, initial: true) { _, latest in
            held = Self.snapshot(for: activityID, latest: latest, held: held)
        }
    }

    /// The card's own notice, or the last one it drew: a leaving card must not turn into the notice that
    /// replaces it.
    static func snapshot(
        for activityID: IslandActivity.ID, latest: BatteryNotificationSnapshot?, held: BatteryNotificationSnapshot?
    ) -> BatteryNotificationSnapshot? {
        if latest?.activityID == activityID { return latest }
        return held?.activityID == activityID ? held : nil
    }
}

#if DEBUG
#Preview("Card — charging") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.charging)
    BatteryCardView(viewModel: viewModel, activityID: "preview", close: {})
        .frame(width: 360, height: 62)
        .background(.black)
        .task { await viewModel.observe() }
}

#Preview("Card — low battery") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.lowBattery)
    BatteryCardView(viewModel: viewModel, activityID: "preview", close: {})
        .frame(width: 360, height: 62)
        .background(.black)
        .environment(\.isIslandContentVisible, true)
        .task { await viewModel.observe() }
}

#Preview("Card — without a notch") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.lowBattery)
    BatteryCardView(viewModel: viewModel, activityID: "preview", close: {})
        .frame(width: 360, height: 94)
        .background(.black)
        .environment(\.islandHasNotch, false)
        .task { await viewModel.observe() }
}

#Preview("Card — Low Power Mode") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.lowPowerMode)
    BatteryCardView(viewModel: viewModel, activityID: "preview", close: {})
        .frame(width: 360, height: 62)
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

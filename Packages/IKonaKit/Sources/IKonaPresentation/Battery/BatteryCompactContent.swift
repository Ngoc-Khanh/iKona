import IKonaDomain
import SwiftUI

/// The room the time-to-full notice asks for. Its content is pinned to the island's outer edges, and the
/// room keeps the inner end of the widest content 6 pt from the notch.
enum BatteryCompactMetrics {
    /// Extra room on each side of the compact island.
    static let sideRoom: CGFloat = 54
    /// The glyph, its gap and "100%"; the time fits it too.
    static let contentWidth: CGFloat = 72
    /// Distance from the island's outer edge, on top of the host's compact inset.
    static let edgeInset: CGFloat = 7
    /// What is left of the content beside a pill's middle once it fills the room.
    static let pillContentWidth = contentWidth + edgeInset - sideRoom
}

/// One side of the time-to-full notice: the battery and its level, or how long is left.
struct BatteryCompactContent: View {
    @State var viewModel: BatteryViewModel
    /// The battery activity this content was made for.
    let activityID: IslandActivity.ID
    let edge: HorizontalEdge
    @State private var held: BatteryNotificationSnapshot?

    var body: some View {
        let latest = viewModel.displayedSnapshot
        let isLeading = edge == .leading
        let outerEdge: Alignment = isLeading ? .leading : .trailing
        let offset = BatteryCompactMetrics.sideRoom - BatteryCompactMetrics.edgeInset
        Color.clear.overlay(alignment: outerEdge) {
            if let snapshot = BatteryCardView.snapshot(for: activityID, latest: latest, held: held) {
                content(snapshot)
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: BatteryCompactMetrics.contentWidth, alignment: outerEdge)
                    .islandEntranceStep(isLeading ? 0 : 1)
                    .offset(x: isLeading ? -offset : offset)
            }
        }
        .onChange(of: latest, initial: true) { _, latest in
            held = BatteryCardView.snapshot(for: activityID, latest: latest, held: held)
        }
    }

    @ViewBuilder
    private func content(_ snapshot: BatteryNotificationSnapshot) -> some View {
        let kind = snapshot.kind, status = snapshot.status
        if edge == .leading {
            HStack(spacing: 5) {
                BatteryGlyph(level: status.level, fill: kind.fill, shell: kind.shell,
                             boltOutline: kind.isCharging && status.isOnPowerAdapter ? kind.capsule : nil)
                    .scaleEffect(0.75)
                    .frame(width: 31, height: 15)
                Text(verbatim: (Double(status.percentage) / 100).formatted(.percent))
                    .foregroundStyle(.white)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: BatteryFormat.spoken(kind, status)))
            .accessibilityValue(Text(verbatim: BatteryFormat.spokenValue(kind, status)))
        } else {
            Text(verbatim: BatteryFormat.compactTimeToFull(status))
                .foregroundStyle(kind.fill)
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview("Compact — time to full") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.timeToFull)
    HStack(spacing: 0) {
        BatteryCompactContent(viewModel: viewModel, activityID: "preview", edge: .leading)
        Color.clear.frame(width: 220)
        BatteryCompactContent(viewModel: viewModel, activityID: "preview", edge: .trailing)
    }
    .frame(width: 296, height: 38)
    .padding(.horizontal, BatteryCompactMetrics.sideRoom + 7)
    .background(.black)
    .environment(\.isIslandContentVisible, true)
    .task { await viewModel.observe() }
}
#endif

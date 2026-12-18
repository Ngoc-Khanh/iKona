import IKonaDomain
import SwiftUI

/// The expanded battery card below the notch: the glyph, the notice over what the battery is doing, and
/// the percentage in the notice's tint.
struct BatteryCardView: View {
    enum Metrics {
        /// How far the card's expanded island reaches below the notch (DESIGN.md content-sized card).
        static let height: CGFloat = 58
        /// How far the card's expanded island reaches beyond each side of the compact island.
        static let sideRoom: CGFloat = 24
        static let leadingInset: CGFloat = 16
        static let trailingInset: CGFloat = 16
        static let glyphToText: CGFloat = 12
        static let textToPercentage: CGFloat = 10
        static let statusSize: CGFloat = 12
        static let detailSize: CGFloat = 15
    }

    @State var viewModel: BatteryViewModel

    var body: some View {
        if let snapshot = viewModel.displayedSnapshot {
            HStack(spacing: 0) {
                BatteryGlyph(
                    level: snapshot.status.level,
                    tint: snapshot.kind.tint,
                    size: .card,
                    isCharging: snapshot.kind == .charging
                )
                .padding(.trailing, Metrics.glyphToText)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: snapshot.kind.title)
                        .font(.system(size: Metrics.statusSize, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.675))
                    Text(verbatim: BatteryFormat.detail(snapshot.status))
                        .font(.system(size: Metrics.detailSize, weight: .bold))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.8)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, Metrics.textToPercentage)
                Text(verbatim: BatteryFormat.percentText(snapshot.status))
                    .font(.system(size: Metrics.detailSize, weight: .bold).monospacedDigit())
                    .foregroundStyle(snapshot.kind.tint)
            }
            .padding(.leading, Metrics.leadingInset)
            .padding(.trailing, Metrics.trailingInset)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .combine)
        }
    }
}

#if DEBUG
#Preview("Card — charging") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.charging)
    BatteryCardView(viewModel: viewModel)
        .frame(width: 344, height: 96)
        .background(.black)
        .task { await viewModel.observe() }
}

#Preview("Card — low battery") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.lowBattery)
    BatteryCardView(viewModel: viewModel)
        .frame(width: 344, height: 96)
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

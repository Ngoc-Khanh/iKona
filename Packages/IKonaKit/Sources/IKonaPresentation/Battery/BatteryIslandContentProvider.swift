import IKonaDomain
import SwiftUI

/// Registers the battery notice with the Island host: the notice's symbol and name beside the notch, the
/// level on the other side, opening into a small status card.
public struct BatteryIslandContentProvider: IslandContentProvider {
    private let viewModel: BatteryViewModel

    public init(viewModel: BatteryViewModel) {
        self.viewModel = viewModel
    }

    public var kind: IslandActivityKind { .battery }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(BatteryCompactLeading(viewModel: viewModel))
    }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(BatteryCompactTrailing(viewModel: viewModel))
    }

    /// Waits for this activity's snapshot, so the island opens once to the room the notice needs.
    public func compactEntryExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        guard let snapshot = viewModel.snapshot, snapshot.activityID == activity.id else { return nil }
        let preferences = viewModel.preferences
        return IslandCompactExtent(
            leading: BatteryCompactMetrics.leadingRoom(for: snapshot.kind, hidesLabel: preferences.hidesLabel),
            trailing: BatteryCompactMetrics.trailingRoom(hidesPercentage: preferences.hidesPercentage)
        )
    }

    /// The card needs less than the standard expanded island: a flat strip below the notch.
    public func expandedExtent(for activity: IslandActivity) -> IslandCompactExtent? {
        let metrics = BatteryCardView.Metrics.self
        return IslandCompactExtent(leading: metrics.sideRoom, trailing: metrics.sideRoom, bottom: metrics.height)
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(BatteryCardView(viewModel: viewModel))
    }
}

/// Content is pinned to the island's outer edges and drawn into the room requested by
/// `compactEntryExtent`, like the Display HUD, keeping its gap to the notch.
enum BatteryCompactMetrics {
    static let symbolWidth: CGFloat = 15
    static let symbolToLabel: CGFloat = 6
    /// The part of the leading content the host's compact box holds without extra room.
    static let leadingBoxShare: CGFloat = 19
    /// The part of the trailing content the host's compact box holds without extra room.
    static let trailingBoxShare: CGFloat = 11
    /// Extra distance from the island's outer edge, on top of the host's compact inset.
    static let leadingEdgeInset: CGFloat = 3
    static let trailingEdgeInset: CGFloat = 4.5
    static let percentageToGlyph: CGFloat = 6
    /// "100%" at 12 semibold with monospaced digits.
    static let percentageWidth: CGFloat = 36

    /// The widest label at 12 semibold in English and Vietnamese.
    static func labelWidth(for kind: BatteryNoticeKind) -> CGFloat {
        switch kind {
        case .charging: 55
        case .lowBattery: 71
        case .lowPowerMode: 100
        }
    }

    static func leadingContentWidth(for kind: BatteryNoticeKind) -> CGFloat {
        symbolWidth + symbolToLabel + labelWidth(for: kind)
    }

    static func leadingRoom(for kind: BatteryNoticeKind, hidesLabel: Bool) -> CGFloat {
        hidesLabel ? 0 : leadingContentWidth(for: kind) - leadingBoxShare
    }

    static func trailingRoom(hidesPercentage: Bool) -> CGFloat {
        let glyph = BatteryGlyph.Size.compact.width - trailingBoxShare
        return hidesPercentage ? glyph : glyph + percentageToGlyph + percentageWidth
    }
}

private struct BatteryCompactLeading: View {
    @State var viewModel: BatteryViewModel

    var body: some View {
        if let snapshot = viewModel.displayedSnapshot {
            let hidesLabel = viewModel.preferences.hidesLabel
            let room = BatteryCompactMetrics.leadingRoom(for: snapshot.kind, hidesLabel: hidesLabel)
            Color.clear.overlay(alignment: .leading) {
                HStack(spacing: BatteryCompactMetrics.symbolToLabel) {
                    Image(systemName: snapshot.kind.systemImage)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(snapshot.kind.tint)
                        .frame(width: BatteryCompactMetrics.symbolWidth)
                    if !hidesLabel {
                        Text(verbatim: snapshot.kind.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .fixedSize(horizontal: hidesLabel, vertical: false)
                .frame(width: hidesLabel ? nil : BatteryCompactMetrics.leadingContentWidth(for: snapshot.kind), alignment: .leading)
                .offset(x: -max(room - BatteryCompactMetrics.leadingEdgeInset, 0))
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct BatteryCompactTrailing: View {
    @State var viewModel: BatteryViewModel

    var body: some View {
        if let snapshot = viewModel.displayedSnapshot {
            let hidesPercentage = viewModel.preferences.hidesPercentage
            let room = BatteryCompactMetrics.trailingRoom(hidesPercentage: hidesPercentage)
            Color.clear.overlay(alignment: .trailing) {
                HStack(spacing: BatteryCompactMetrics.percentageToGlyph) {
                    if !hidesPercentage {
                        Text(verbatim: BatteryFormat.percentText(snapshot.status))
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    BatteryGlyph(
                        level: snapshot.status.level,
                        tint: snapshot.kind.tint,
                        isCharging: snapshot.kind == .charging,
                        fillsOnAppear: snapshot.kind == .charging
                    )
                }
                .fixedSize()
                .offset(x: room - BatteryCompactMetrics.trailingEdgeInset)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: BatteryFormat.percentText(snapshot.status)))
        }
    }
}

#if DEBUG
#Preview("Compact — Low Power Mode") {
    let viewModel = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.lowPowerMode)
    HStack(spacing: 220) {
        BatteryCompactLeading(viewModel: viewModel).frame(width: 30)
        BatteryCompactTrailing(viewModel: viewModel).frame(width: 30)
    }
    .frame(width: 520, height: 38)
    .background(.black)
    .task { await viewModel.observe() }
}
#endif

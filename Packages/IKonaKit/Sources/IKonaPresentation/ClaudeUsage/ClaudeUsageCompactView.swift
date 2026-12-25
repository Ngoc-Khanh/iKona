import IKonaDomain
import IKonaApplication
import SwiftUI

/// One side of the compact island: the mascot (leading) or the usage ring (trailing).
struct ClaudeUsageCompactView: View {
    enum Side {
        case leading
        case trailing
    }

    /// While the line below is open, both sides grow into the room it opens, as the artwork does when
    /// Music peeks; together, so the island stays balanced around the notch. Without that room they stay
    /// put, or the mascot would grow towards the notch.
    private static let peekScale: CGFloat = 1.4
    /// The host adds the room outside the side, so only this shift moves the grown mascot away from
    /// the notch: 6 pt keeps it about 6.5 pt clear.
    private static let peekOffset = CGSize(width: 6, height: 6)
    /// 14 pt tall makes the mascot 21 pt wide: centred in the 31 pt side, it stays 5 pt from the notch.
    private static let mascotHeight: CGFloat = 14
    private static let ringLineWidth: CGFloat = 2.25

    @State private var viewModel: ClaudeUsageViewModel
    private let side: Side
    @Environment(\.islandHoverRegion) private var hoverRegion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.islandHasNotch) private var hasNotch

    init(viewModel: ClaudeUsageViewModel, side: Side) {
        _viewModel = State(initialValue: viewModel)
        self.side = side
    }

    var body: some View {
        switch side {
        case .leading:
            peeking(ClaudeUsagePlayingMascot(
                pose: viewModel.pose, set: viewModel.mascot, height: Self.mascotHeight,
                mode: hoverRegion == .leading ? .compactHover : .compactIdle
            ), outward: -1)
                // The compact content stays in the hierarchy for the activity's whole lifetime, so these
                // tasks follow the usage and the island in both modes.
                .task { await viewModel.observe() }
                .task { await viewModel.observeExpansion() }
        case .trailing:
            peeking(trailingIndicator, outward: 1)
        }
    }

    @ViewBuilder
    private var trailingIndicator: some View {
        if viewModel.snapshot.usage?.isCostOnly == true {
            Text("API", bundle: .module)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
                .accessibilityLabel(Text("API billing", bundle: .module))
        } else {
            ClaudeUsageRing(fraction: viewModel.ringFraction, level: viewModel.level, lineWidth: Self.ringLineWidth)
                // Half the stroke is drawn outside the ring's frame; at a pill's outer edge it would show.
                .padding(.trailing, hasNotch ? 0 : Self.ringLineWidth / 2)
        }
    }

    private var isPeeking: Bool { viewModel.opensHoverRow(at: hoverRegion) }

    /// `outward` is -1 on the leading side and 1 on the trailing one.
    private func peeking(_ content: some View, outward: CGFloat) -> some View {
        content
            .scaleEffect(isPeeking ? Self.peekScale : 1)
            .offset(
                x: isPeeking ? outward * Self.peekOffset.width : 0,
                y: isPeeking ? Self.peekOffset.height : 0
            )
            .animation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.2), value: isPeeking)
            // Centred beside a notch; a pill has them at its outer edge.
            .frame(maxWidth: hasNotch ? nil : .infinity, alignment: outward < 0 ? .leading : .trailing)
    }
}

#if DEBUG
#Preview("Compact") {
    let viewModel = ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.normal)
    HStack {
        ClaudeUsageCompactView(viewModel: viewModel, side: .leading)
        Spacer()
        ClaudeUsageCompactView(viewModel: viewModel, side: .trailing)
    }
    .padding(.horizontal, 12)
    .frame(width: 270, height: 32)
    .background(.black)
}
#endif

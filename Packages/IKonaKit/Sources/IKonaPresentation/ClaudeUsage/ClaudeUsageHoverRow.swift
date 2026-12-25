import IKonaDomain
import IKonaApplication
import SwiftUI

/// The line that opens below the compact island: what is left and when it resets while the mascot is
/// pointed at, the fullest limit's bar while the ring is.
struct ClaudeUsageHoverRow: View {
    /// Music’s height and type, so the two open alike; wider, for the mascot to grow and type clear of the notch.
    private static let height: CGFloat = 44
    private static let sideRoom: CGFloat = 16

    @State private var viewModel: ClaudeUsageViewModel
    @Environment(\.islandHoverRegion) private var hoverRegion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: ClaudeUsageViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            switch hoverRegion {
            case .leading where isCostOnly, .trailing where isCostOnly:
                Text("API billing · No plan limits", bundle: .module)
                    .transition(.blurReplace)
            case .leading:
                if let session = viewModel.sessionLimit {
                    Text(verbatim: ClaudeUsageFormat.summary(session, now: viewModel.now))
                        .transition(.blurReplace)
                }
            case .trailing:
                if let limit = viewModel.highestLimit {
                    progress(limit).transition(.blurReplace)
                }
            case .center, nil:
                EmptyView()
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.white.opacity(0.675))
        .lineLimit(1)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .frame(height: Self.height)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.3, bounce: 0), value: hoverRegion)
        .islandCompactExtent(isShown ? IslandCompactExtent(
            leading: Self.sideRoom, trailing: Self.sideRoom, bottom: Self.height
        ) : .zero)
    }

    private var isCostOnly: Bool { viewModel.snapshot.usage?.isCostOnly == true }

    private var isShown: Bool { viewModel.opensHoverRow(at: hoverRegion) }

    private func progress(_ limit: ClaudeUsageLimit) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: ClaudeUsageFormat.title(limit.window))
            ClaudeUsageBar(used: limit.used)
            Text(verbatim: ClaudeUsageFormat.percentText(limit.used))
                .monospacedDigit()
        }
    }
}

/// How much of a limit is used, in the colour of its level.
struct ClaudeUsageBar: View {
    let used: Double

    var body: some View {
        Capsule()
            .fill(.white.opacity(0.15))
            .frame(height: 4)
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    Capsule()
                        .fill(ClaudeUsageLevel(used: used).color)
                        .frame(width: geometry.size.width * min(max(used, 0), 1))
                }
            }
    }
}

#if DEBUG
#Preview("Hover rows") {
    let viewModel = ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.normal)
    VStack {
        ClaudeUsageHoverRow(viewModel: viewModel).environment(\.islandHoverRegion, .leading)
        ClaudeUsageHoverRow(viewModel: viewModel).environment(\.islandHoverRegion, .trailing)
    }
    .frame(width: 280)
    .background(.black)
    .task { await viewModel.observe() }
}
#endif

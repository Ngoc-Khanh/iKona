import IKonaDomain
import SwiftUI

/// Claude Usage in the droplet: the session ring around the mascot.
struct ClaudeUsageAsideBadge: View {
    @State private var viewModel: ClaudeUsageViewModel

    init(viewModel: ClaudeUsageViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            // An API cost has no limit to draw.
            if viewModel.snapshot.usage?.isCostOnly != true {
                // The line is centred on the circle: 25.5 plus 2.5 is as wide as the other badges' 28.
                ClaudeUsageRing(fraction: viewModel.ringFraction, level: viewModel.level, diameter: 25.5,
                                lineWidth: 2.5, showsExhaustedMark: false)
            }
            ClaudeUsagePlayingMascot(pose: viewModel.pose, set: viewModel.mascot, height: 11, mode: .compactIdle)
        }
        .frame(width: 28, height: 28)
        .task { await viewModel.observe() }
    }
}

#if DEBUG
#Preview("Claude aside badge") {
    ClaudeUsageAsideBadge(viewModel: ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.normal))
        .environment(\.isIslandContentVisible, true)
        .padding()
        .background(.black)
}
#endif

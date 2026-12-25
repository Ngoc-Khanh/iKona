import IKonaDomain
import SwiftUI

/// One side's ⏮/⏭ feedback, drawn by the host behind the compact island's outer edge. Classic springs an
/// ear out of the compact row and stays while the track peek is open, so the side and the row below close
/// as one block; Droplet pops a detached badge.
struct MusicMediaKeyView: View {
    @State private var viewModel: MusicMediaKeyViewModel
    @State private var musicViewModel: MusicViewModel
    private let key: MediaKey
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: MusicMediaKeyViewModel, musicViewModel: MusicViewModel, key: MediaKey) {
        _viewModel = State(initialValue: viewModel)
        _musicViewModel = State(initialValue: musicViewModel)
        self.key = key
    }

    var body: some View {
        let shownID = viewModel.feedback?.key == key ? viewModel.feedback?.id : nil
        let isPeekShown = musicViewModel.isPeekShown
        ZStack {
            MusicMediaKeyEar(
                key: key, isShown: shownID != nil && viewModel.mediaKeyStyle == .classic, isPeekShown: isPeekShown
            )
            liquid(isShown: shownID != nil && viewModel.mediaKeyStyle == .droplet && isVisible)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        // Mounted for the activity's whole lifetime in both styles, so it ends every press.
        .task(id: shownID) { await endFeedback(id: shownID) }
        .onChange(of: isPeekShown, initial: true) { viewModel.holdFeedbackOpen(isPeekShown) }
    }

    /// Stays mounted while the content is hidden, so a badge that is out goes back in with its own motion.
    @ViewBuilder
    private func liquid(isShown: Bool) -> some View {
        if viewModel.mediaKeyStyle == .droplet {
            IslandDropletView(edge: key == .previousTrack ? .leading : .trailing, isShown: isShown) {
                Image(systemName: key == .previousTrack ? "backward.end.fill" : "forward.end.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            // Its resting pose is only kept up while motion is on, so switching Reduce Motion starts it anew.
            .id(reduceMotion)
        }
    }

    private func endFeedback(id: Int?) async {
        guard let id else { return }
        try? await Task.sleep(for: MusicMediaKeyViewModel.feedbackDuration)
        guard !Task.isCancelled else { return }
        viewModel.endFeedback(id: id)
    }
}

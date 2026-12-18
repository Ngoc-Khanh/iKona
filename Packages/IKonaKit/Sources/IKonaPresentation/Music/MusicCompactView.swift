import IKonaDomain
import SwiftUI

/// One side of the compact island: the artwork against the leading edge or the waveform against the
/// trailing one. Pointing at the artwork peeks at the track below the island; on the
/// waveform it becomes a play/pause button. ⏮ and ⏭ on the keyboard show beyond their side (drawn by
/// `MusicMediaKeyView`); in the Classic style a press opens the track peek with them, so the island opens
/// as one block.
struct MusicCompactView: View {
    enum Side {
        case leading
        case trailing
    }

    private static let peekArtworkScale: CGFloat = 1.4
    /// How long the Classic ear springs out before the track peek opens below it.
    static let mediaKeyPeekDelay: Duration = .milliseconds(250)

    @State private var viewModel: MusicViewModel
    @State private var mediaKeyViewModel: MusicMediaKeyViewModel
    private let side: Side
    @Environment(\.islandHoverRegion) private var hoverRegion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: MusicViewModel, mediaKeyViewModel: MusicMediaKeyViewModel, side: Side) {
        _viewModel = State(initialValue: viewModel)
        _mediaKeyViewModel = State(initialValue: mediaKeyViewModel)
        self.side = side
    }

    var body: some View {
        switch side {
        case .leading:
            MusicArtworkView(
                image: viewModel.artworkImage,
                artworkID: viewModel.artworkImageID,
                songID: viewModel.songID,
                size: 20,
                cornerRadius: 5
            )
            .scaleEffect(showsArtworkPeek ? Self.peekArtworkScale : 1, anchor: .trailing)
            .animation(reduceMotion ? nil : IslandAnimation.hover(reduceMotion: false), value: showsArtworkPeek)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The compact content stays in the hierarchy for the activity's whole lifetime, so these
            // tasks keep the session and the media keys current in both modes.
            .task { await viewModel.observe() }
            .task { await mediaKeyViewModel.observe() }
            .task(id: hoverRegion == .leading) { await followArtworkHover() }
            .task(id: mediaKeyViewModel.classicFeedback?.id) { await peekAtMediaKey() }
        case .trailing:
            trailing
                .frame(maxWidth: .infinity, alignment: .trailing)
                .animation(reduceMotion ? nil : .spring(duration: 0.25, bounce: 0), value: showsPlayPause)
        }
    }

    @ViewBuilder
    private var trailing: some View {
        if showsPlayPause {
            Button {
                Task { await viewModel.togglePlayPause() }
            } label: {
                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.isPlaying ? Text("Pause", bundle: .module) : Text("Play", bundle: .module))
            .transition(.scale(scale: 0.6).combined(with: .opacity))
        } else {
            MusicWaveformView(
                isPlaying: viewModel.isPlaying,
                tint: tint,
                barCount: 5,
                barWidth: 2,
                barSpacing: 1.5,
                height: 14
            )
            .transition(.scale(scale: 0.6).combined(with: .opacity))
        }
    }

    /// The artwork grows only while the peek holds its outer room open, whatever opened it.
    private var showsArtworkPeek: Bool {
        viewModel.isPeekShown
    }

    private var showsPlayPause: Bool {
        hoverRegion == .trailing && viewModel.nowPlaying != nil
    }

    private var tint: Color {
        viewModel.artworkTint.map { Color(cgColor: $0) } ?? .white
    }

    /// A Classic press opens the track peek after its ear, so the ear leads and the title follows. A
    /// cancelled wait still reveals its own press, so the peek is never left held back.
    private func peekAtMediaKey() async {
        guard mediaKeyViewModel.classicFeedback != nil else { return }
        let press = viewModel.peekAtMediaKey()
        try? await Task.sleep(for: Self.mediaKeyPeekDelay)
        viewModel.revealMediaKeyPeek(press)
    }

    /// Opens the peek as soon as the pointer is on the artwork, and closes it when the pointer leaves.
    private func followArtworkHover() async {
        guard hoverRegion == .leading else {
            viewModel.endArtworkPeek()
            return
        }
        viewModel.beginArtworkPeek()
    }
}

#if DEBUG
#Preview("Compact — playing") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    let mediaKeyViewModel = MusicPreviewSupport.mediaKeyViewModel()
    HStack {
        MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .leading)
        Spacer()
        MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .trailing)
    }
    .padding(.horizontal, 12)
    .frame(width: 320, height: 32)
    .background(.black)
}

#Preview("Compact — pointer on the waveform") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    let mediaKeyViewModel = MusicPreviewSupport.mediaKeyViewModel()
    HStack {
        MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .leading)
        Spacer()
        MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .trailing)
    }
    .padding(.horizontal, 12)
    .frame(width: 320, height: 32)
    .background(.black)
    .environment(\.islandHoverRegion, .trailing)
}
#endif

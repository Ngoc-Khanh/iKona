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

    /// How long the Classic ear springs out before the track peek opens below it.
    static let mediaKeyPeekDelay: Duration = .milliseconds(250)

    @State private var viewModel: MusicViewModel
    @State private var mediaKeyViewModel: MusicMediaKeyViewModel
    private let side: Side
    @Environment(\.islandHoverRegion) private var hoverRegion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.islandHasNotch) private var hasNotch

    init(viewModel: MusicViewModel, mediaKeyViewModel: MusicMediaKeyViewModel, side: Side) {
        _viewModel = State(initialValue: viewModel)
        _mediaKeyViewModel = State(initialValue: mediaKeyViewModel)
        self.side = side
    }

    var body: some View {
        switch side {
        case .leading:
            IslandSharedElementSlot(.musicArtwork, in: .compact, size: CGSize(width: 20, height: 20), cornerRadius: 5) {
                MusicArtworkElement(viewModel: viewModel)
            }
            // Hugs the notch; on a pill, which has none, it stays at the outer edge.
            .padding(.trailing, hasNotch ? IslandSpacing.notchInset : 0)
            .frame(maxWidth: .infinity, alignment: hasNotch ? .trailing : .leading)
            // The compact content stays in the hierarchy for the activity's whole lifetime, so these
            // tasks keep the session and the media keys current in both modes.
            .task { await viewModel.observe() }
            .task { await mediaKeyViewModel.observe() }
            .task(id: hoverRegion == .leading) { await followArtworkHover() }
            .task(id: mediaKeyViewModel.classicFeedback?.id) { await peekAtMediaKey() }
        case .trailing:
            trailing
                .frame(maxWidth: .infinity, alignment: hasNotch ? .leading : .trailing)
                .animation(reduceMotion ? nil : .spring(duration: 0.25, bounce: 0), value: showsPlayPause)
        }
    }

    /// The waveform's place is always there and the button sits over it, both centred 13 pt from the notch:
    /// the 16 pt slot is inset 5 pt and the 22 pt button 2 pt. A pill has them at its outer edge instead.
    private var trailing: some View {
        ZStack(alignment: hasNotch ? .leading : .trailing) {
            IslandSharedElementSlot(.musicWaveform, in: .compact, size: CGSize(width: 16, height: 14)) {
                MusicWaveformElement(viewModel: viewModel)
            }
            .padding(.leading, hasNotch ? IslandSpacing.notchInset : 0)
            if showsPlayPause {
                playPauseButton
                    .padding(hasNotch ? .leading : .trailing, hasNotch ? IslandSpacing.notchInset - 3 : -3)
            }
        }
    }

    private var playPauseButton: some View {
        Button {
            Task { await viewModel.togglePlayPause() }
        } label: {
            Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
                .background(glow)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.isPlaying ? Text("Pause", bundle: .module) : Text("Play", bundle: .module))
        .transition(.scale(scale: 0.6).combined(with: .opacity))
    }

    /// The soft white light behind the button. It is gone 13 pt from its centre, which is
    /// where the notch begins.
    private var glow: some View {
        EllipticalGradient(stops: [
            .init(color: Color.white.opacity(0.3), location: 0),
            .init(color: Color.white.opacity(0.25), location: 0.4),
            .init(color: Color.white.opacity(0.15), location: 0.6),
            .init(color: Color.white.opacity(0.08), location: 0.75),
            .init(color: Color.white.opacity(0), location: 1),
        ])
        .frame(width: 26, height: 28)
        .allowsHitTesting(false)
    }

    private var showsPlayPause: Bool {
        MusicWaveformElement.isHidden(mode: .compact, hoverRegion: hoverRegion, hasSong: viewModel.nowPlaying != nil)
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

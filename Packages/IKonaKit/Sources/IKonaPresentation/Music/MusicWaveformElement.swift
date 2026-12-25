import IKonaDomain
import SwiftUI

/// The waveform in both compact and expanded, centred in its slot. Under the pointer the compact one makes
/// way for the play/pause button, which the compact content draws in the same place.
struct MusicWaveformElement: View {
    @State private var viewModel: MusicViewModel
    @Environment(\.islandSharedElementMode) private var mode
    @Environment(\.islandHoverRegion) private var hoverRegion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: MusicViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    static func isHidden(mode: IslandMode, hoverRegion: IslandHoverRegion?, hasSong: Bool) -> Bool {
        mode == .compact && hoverRegion == .trailing && hasSong
    }

    var body: some View {
        let isHidden = Self.isHidden(mode: mode, hoverRegion: hoverRegion, hasSong: viewModel.nowPlaying != nil)
        MusicWaveformView(
            isPlaying: viewModel.isPlaying,
            tint: viewModel.artworkTint.map { Color(cgColor: $0) } ?? .white,
            barCount: 5, barWidth: 2, barSpacing: 1.5, height: 14,
            feed: feed
        )
        .scaleEffect(isHidden ? 0.6 : 1)
        .opacity(isHidden ? 0 : 1)
        .animation(reduceMotion ? nil : .spring(duration: 0.25, bounce: 0), value: isHidden)
    }

    private var feed: WaveformBars.Feed? {
        viewModel.audioLevelsBundleID.map { bundleID in
            WaveformBars.Feed(id: bundleID) { [viewModel] show in
                await viewModel.followAudioLevels(of: bundleID) { show($0?.bands) }
            }
        }
    }
}

#if DEBUG
#Preview("Waveform element") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    MusicWaveformElement(viewModel: viewModel)
        .padding()
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

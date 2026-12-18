import SwiftUI

/// The expanded player: artwork, title (a click opens the playing app) and artist, the seekable progress
/// bar and the controls row. The output button swaps the progress bar for the volume and the transport
/// buttons for the output devices; collapsing the island swaps them back.
struct MusicExpandedView: View {
    @State private var viewModel: MusicViewModel
    @State private var outputViewModel: MusicOutputViewModel
    @State private var isShowingOutput = false
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: MusicViewModel, outputViewModel: MusicOutputViewModel) {
        _viewModel = State(initialValue: viewModel)
        _outputViewModel = State(initialValue: outputViewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                ZStack {
                    if isShowingOutput {
                        MusicVolumeBar(viewModel: outputViewModel)
                            .transition(MusicRowSwap.transition(reduceMotion: reduceMotion))
                    } else {
                        MusicProgressBar(viewModel: viewModel, tint: tint)
                            .transition(MusicRowSwap.transition(reduceMotion: reduceMotion))
                    }
                }
                .padding(.top, Layout.progressTop)
                MusicControlsRow(viewModel: viewModel, outputViewModel: outputViewModel, isShowingOutput: $isShowingOutput)
                    .padding(.top, Layout.controlsTop)
            }
            .padding(.horizontal, Layout.rowInset)
        }
        .foregroundStyle(.white)
        .padding([.top, .horizontal], Layout.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // The output is observed only while the player is on screen.
        .task(id: isVisible) {
            guard isVisible else { return }
            await outputViewModel.observe()
        }
        .onChange(of: isVisible) { _, isVisible in
            if !isVisible { isShowingOutput = false }
        }
    }

    /// The artwork in the top-left corner beside the notch, the track text starting just below the
    /// notch's edge, and the waveform level with the artwork in the top-right corner. Paused artwork
    /// shrinks a little within its box and dims.
    private var header: some View {
        HStack(alignment: .top, spacing: Layout.artworkSpacing) {
            MusicArtworkView(
                image: viewModel.artworkImage,
                artworkID: viewModel.artworkImageID,
                songID: viewModel.songID,
                size: Layout.artworkSize,
                cornerRadius: Layout.artworkCornerRadius
            )
            .scaleEffect(isPaused ? Layout.pausedArtworkScale : 1)
            .opacity(isPaused ? Layout.pausedArtworkOpacity : 1)
            .animation(.spring(duration: 0.6, bounce: 0.4), value: isPaused)
            trackText
                .padding(.top, Layout.textTop)
            Spacer(minLength: 4)
            MusicWaveformView(
                isPlaying: viewModel.isPlaying,
                tint: tint,
                barCount: Layout.waveformBarCount,
                barWidth: Layout.waveformBarWidth,
                barSpacing: Layout.waveformBarSpacing,
                height: Layout.waveformHeight
            )
            .frame(width: Layout.waveformBox, height: Layout.waveformBox)
            .padding(.top, Layout.waveformTop)
            .padding(.trailing, Layout.waveformTrailing)
        }
        .frame(height: Layout.artworkSize, alignment: .top)
    }

    /// Clicking the title brings the playing app to the front.
    private var trackText: some View {
        MusicTrackText(
            title: viewModel.title,
            artist: viewModel.artist,
            onTitleTap: viewModel.canOpenPlayer ? { Task { await viewModel.openPlayer() } } : nil
        )
    }

    private var isPaused: Bool {
        viewModel.nowPlaying != nil && !viewModel.isPlaying
    }

    private var tint: Color {
        viewModel.artworkTint.map { Color(cgColor: $0) } ?? .white
    }
}

/// Tuned on a 380 × 178 pt island under a 38 pt notch: the artwork's centre is level with the
/// waveform, the progress row is centred 93.5 pt from the top and the controls 135 pt.
private enum Layout {
    static let margin: CGFloat = 18
    /// The progress and control rows sit a little further in than the header.
    static let rowInset: CGFloat = 3
    static let artworkSize: CGFloat = 56
    static let artworkCornerRadius: CGFloat = 12
    static let pausedArtworkScale: CGFloat = 0.85
    static let pausedArtworkOpacity = 0.6
    static let artworkSpacing: CGFloat = 11.5
    /// Drops the track text below the notch's lower edge.
    static let textTop: CGFloat = 23
    static let waveformBox: CGFloat = 24
    static let waveformTop: CGFloat = 16
    static let waveformTrailing: CGFloat = 6
    static let waveformBarCount = 6
    static let waveformBarWidth: CGFloat = 2
    static let waveformBarSpacing: CGFloat = 2
    static let waveformHeight: CGFloat = 15
    static let progressTop: CGFloat = 10.5
    static let controlsTop: CGFloat = 9.5
}

#if DEBUG
#Preview("Expanded — playing") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    MusicExpandedView(viewModel: viewModel, outputViewModel: MusicPreviewSupport.outputViewModel())
        .frame(width: 380, height: 178)
        .background(.black)
        .task { await viewModel.observe() }
}

#Preview("Expanded — nothing playing") {
    let viewModel = MusicPreviewSupport.viewModel(nil)
    MusicExpandedView(viewModel: viewModel, outputViewModel: MusicPreviewSupport.outputViewModel())
        .frame(width: 380, height: 178)
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

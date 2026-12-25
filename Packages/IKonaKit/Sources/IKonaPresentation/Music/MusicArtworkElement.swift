import IKonaDomain
import SwiftUI

/// How the artwork looks in the slot it sits in.
nonisolated struct MusicArtworkStyle: Equatable {
    let peekScale: CGFloat
    let scale: CGFloat
    let opacity: Double

    init(mode: IslandMode, isPeekShown: Bool, isPaused: Bool) {
        peekScale = mode == .compact && isPeekShown ? 1.4 : 1
        scale = isPaused ? 0.85 : 1
        opacity = isPaused ? 0.6 : 1
    }
}

/// The artwork in both compact and expanded. The compact one grows away from the notch while the peek
/// holds its outer room open. Both shrink a little and dim while paused.
public struct MusicArtworkElement: View {
    @State private var viewModel: MusicViewModel
    @Environment(\.islandSharedElementMode) private var mode
    @Environment(\.islandSharedElementSize) private var size
    @Environment(\.islandSharedElementCornerRadius) private var cornerRadius
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(viewModel: MusicViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        let isPaused = viewModel.nowPlaying != nil && !viewModel.isPlaying
        let style = MusicArtworkStyle(mode: mode, isPeekShown: viewModel.isPeekShown, isPaused: isPaused)
        MusicArtworkView(
            image: viewModel.artworkImage,
            artworkID: viewModel.artworkImageID,
            songID: viewModel.songID,
            size: size.width,
            cornerRadius: cornerRadius
        )
        .scaleEffect(style.peekScale, anchor: .trailing)
        .animation(reduceMotion ? nil : IslandAnimation.hover(reduceMotion: false), value: viewModel.isPeekShown)
        .scaleEffect(style.scale)
        .opacity(style.opacity)
        .animation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.3), value: isPaused)
    }
}

#if DEBUG
#Preview("Artwork element — expanded") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    MusicArtworkElement(viewModel: viewModel)
        .environment(\.islandSharedElementMode, .expanded)
        .environment(\.islandSharedElementSize, CGSize(width: 56, height: 56))
        .environment(\.islandSharedElementCornerRadius, 14)
        .padding()
        .background(.black)
        .task { await viewModel.observe() }
}
#endif

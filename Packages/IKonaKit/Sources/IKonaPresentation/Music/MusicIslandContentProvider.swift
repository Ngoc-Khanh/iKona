import IKonaDomain
import SwiftUI

/// Draws the Music activity from one shared ViewModel, and the player as the island's home content, so
/// hovering the notch opens it even when nothing is playing.
public struct MusicIslandContentProvider: IslandContentProvider, IslandHomeContentProvider {
    private let viewModel: MusicViewModel
    private let outputViewModel: MusicOutputViewModel
    private let mediaKeyViewModel: MusicMediaKeyViewModel

    public init(
        viewModel: MusicViewModel,
        outputViewModel: MusicOutputViewModel,
        mediaKeyViewModel: MusicMediaKeyViewModel
    ) {
        self.viewModel = viewModel
        self.outputViewModel = outputViewModel
        self.mediaKeyViewModel = mediaKeyViewModel
    }

    public var kind: IslandActivityKind { .music }

    /// The player is both the activity's expanded content and the home content, so pausing in it (the
    /// activity leaves) or playing from it (the activity appears) keeps it in place.
    public var expandedActivityKind: IslandActivityKind? { .music }

    public func compactLeading(for activity: IslandActivity) -> AnyView {
        AnyView(MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .leading))
    }

    public func compactTrailing(for activity: IslandActivity) -> AnyView {
        AnyView(MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .trailing))
    }

    /// The artwork.
    public func compactContentWidth(for activity: IslandActivity) -> CGFloat { 20 }

    public func compactBottom(for activity: IslandActivity) -> AnyView {
        AnyView(MusicPeekView(viewModel: viewModel))
    }

    public func compactAdornment(for activity: IslandActivity, edge: HorizontalEdge) -> AnyView {
        AnyView(MusicMediaKeyView(
            viewModel: mediaKeyViewModel, musicViewModel: viewModel, key: edge == .leading ? .previousTrack : .nextTrack
        ))
    }

    public func asideBadge(for activity: IslandActivity) -> AnyView? {
        AnyView(MusicAsideBadge(viewModel: viewModel))
    }

    public func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView {
        AnyView(MusicExpandedView(viewModel: viewModel, outputViewModel: outputViewModel))
    }

    public var expandedContentSurroundsNotch: Bool { true }

    public var sharedElements: [IslandSharedElement] { [.musicArtwork, .musicWaveform] }

    public func sharedElement(_ element: IslandSharedElement) -> AnyView {
        element == .musicWaveform
            ? AnyView(MusicWaveformElement(viewModel: viewModel))
            : AnyView(MusicArtworkElement(viewModel: viewModel))
    }

    /// Follows the session while it rests too, so the player opened from the notch shows the loaded
    /// track and a paused track that resumes is not mistaken for a new one.
    public func home() -> AnyView {
        AnyView(
            MusicExpandedView(viewModel: viewModel, outputViewModel: outputViewModel)
                .task { [viewModel] in await viewModel.observe() }
        )
    }
}

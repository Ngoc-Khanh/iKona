import SwiftUI

/// The quick peek below the compact island: a note, then title and artist, centred when they fit and
/// scrolling when they do not. It asks the island for room while the session peeks, and ends a new
/// track's peek after the chosen duration, or once a long line has scrolled to its end, whichever is later.
struct MusicPeekView: View {
    /// The room the peek takes below the compact island.
    static let height: CGFloat = 44
    /// The island widens by this much on each side while it peeks, giving the line more room.
    private static let sideRoom: CGFloat = 11

    private static let titleFont = Font.system(size: 13, weight: .semibold)
    private static let artistFont = Font.system(size: 13, weight: .medium)
    private static let kerning: CGFloat = 0.05
    private static let titleOpacity = 0.85
    private static let artistOpacity = 0.6
    private static let note = MusicMarqueeSymbol(
        name: "music.note", size: 13, color: .gray.opacity(0.55), padding: 7
    )
    /// Lines the text up with the cues above it: its fade starts at the enlarged artwork's edge and it is
    /// solid 12 pt further in, where the waveform ends.
    private static let horizontalInset: CGFloat = 16
    /// The soft edge a long line slides in and out of; its first letter rests just inside it.
    private static let fadeWidth: CGFloat = 12
    /// How long the end of a long line stays readable before the peek closes.
    private static let endHold: Duration = .milliseconds(500)

    @State private var viewModel: MusicViewModel
    @State private var timing = MusicMarqueeTiming(startDate: .now, longestDistance: 0)
    @State private var reveal: CGFloat = 0
    @State private var memory = MusicMarqueeMemory()
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: MusicViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        let peekText = viewModel.isPeekShown ? viewModel.peekText : nil
        let shownText = isVisible ? peekText : nil
        ZStack {
            if peekText != nil, let title = viewModel.nowPlaying?.track.title {
                MusicMarqueeText(
                    text: title,
                    font: Self.titleFont,
                    leadingInset: Self.fadeWidth,
                    kerning: Self.kerning,
                    color: .white.opacity(Self.titleOpacity),
                    isCentered: true,
                    leadingSymbol: Self.note,
                    detail: viewModel.peekDetail.map {
                        MusicMarqueeDetail(text: $0, font: Self.artistFont, color: .white.opacity(Self.artistOpacity))
                    },
                    fadeWidth: Self.fadeWidth,
                    timing: timing
                )
                    .padding(.horizontal, Self.horizontalInset)
                    .transition(.blurReplace)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height)
        .onPreferenceChange(MusicMarqueeDistanceKey.self) { distance in
            timing.longestDistance = distance
        }
        .onPreferenceChange(MusicMarqueeRevealKey.self) { reveal = $0 }
        // A line that leaves and comes back goes on from where it was.
        .onChange(of: shownText, initial: true) { memory.show(shownText, clock: &timing.startDate, at: .now) }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.3, bounce: 0), value: peekText)
        .islandCompactExtent(peekText == nil ? .zero : IslandCompactExtent(
            leading: Self.sideRoom, trailing: Self.sideRoom, bottom: Self.height
        ))
        .task(id: viewModel.trackPeekID) { await endTrackPeek() }
    }

    private func endTrackPeek() async {
        guard let id = viewModel.trackPeekID else { return }
        try? await Task.sleep(for: viewModel.quickPeek.duration)
        // A long line keeps the peek open until its end has scrolled into view; a late artist restarts the
        // scroll, so this checks again after each wait.
        while !Task.isCancelled, case let remaining = timing.revealDate(of: reveal).timeIntervalSinceNow, remaining > 0 {
            try? await Task.sleep(for: .seconds(remaining) + Self.endHold)
        }
        guard !Task.isCancelled else { return }
        viewModel.endTrackPeek(id: id)
    }
}

#if DEBUG
#Preview("Peek") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    MusicPeekView(viewModel: viewModel)
        .frame(width: 300)
        .background(.black)
        .task {
            async let observing: Void = viewModel.observe()
            try? await Task.sleep(for: .milliseconds(100))
            viewModel.beginArtworkPeek()
            await observing
        }
}
#endif

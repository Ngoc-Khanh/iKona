import SwiftUI

/// The quick peek below the compact island: a note, then title and artist, centred when they fit and
/// scrolling when they do not. It asks the island for room while the session peeks, and ends a new
/// track's peek after the chosen duration, or once a long line has scrolled to its end, whichever is later.
struct MusicPeekView: View {
    /// The room the peek takes below the compact island.
    static let height: CGFloat = 44
    /// The island widens by this much on each side while it peeks, giving the line more room.
    private static let sideRoom: CGFloat = 11

    private static let font = Font.system(size: 13, weight: .semibold)
    private static let kerning: CGFloat = 0.05
    private static let textOpacity = 0.675
    private static let note = MusicMarqueeSymbol(
        name: "music.note", size: 13, color: .gray.opacity(0.55), padding: 7
    )
    private static let horizontalInset: CGFloat = 8
    /// Keeps the first letter out of the marquee's faded edge.
    private static let textInset: CGFloat = 4.5
    /// How long the end of a long line stays readable before the peek closes.
    private static let endHold: Duration = .milliseconds(500)

    @State private var viewModel: MusicViewModel
    @State private var timing = MusicMarqueeTiming(startDate: .now, longestDistance: 0)
    @State private var reveal: CGFloat = 0
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(viewModel: MusicViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        let peekText = viewModel.isPeekShown ? viewModel.peekText : nil
        ZStack {
            if let peekText {
                MusicMarqueeText(
                    text: peekText,
                    font: Self.font,
                    leadingInset: Self.textInset,
                    kerning: Self.kerning,
                    color: .white.opacity(Self.textOpacity),
                    isCentered: true,
                    leadingSymbol: Self.note,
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
        .onChange(of: peekText) { timing.startDate = .now }
        .onChange(of: isVisible) { timing.startDate = .now }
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

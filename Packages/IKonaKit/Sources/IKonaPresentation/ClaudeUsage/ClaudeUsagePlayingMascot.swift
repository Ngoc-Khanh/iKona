import IKonaDomain
import IKonaApplication
import SwiftUI

/// Draws the current mascot frame or the bundled SVG until artwork is ready.
struct ClaudeUsagePlayingMascot: View {
    private struct Playback: Equatable {
        let mode: ClaudeUsageMascotPlayback
        let clicks: Int
        let canAnimate: Bool
        let isLoaded: Bool
    }

    private let pose: ClaudeUsageMascot.Pose
    private let set: ClaudeUsageMascotSet?
    /// The height of the resting figure.
    private let height: CGFloat
    private let mode: ClaudeUsageMascotPlayback
    private let clicks: Int

    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The frame on screen while something plays; `nil` shows the still picture.
    @State private var playing: (frames: ClaudeUsageMascotFrames, index: Int)?

    init(
        pose: ClaudeUsageMascot.Pose,
        set: ClaudeUsageMascotSet?,
        height: CGFloat,
        mode: ClaudeUsageMascotPlayback = .compactIdle,
        clicks: Int = 0
    ) {
        self.pose = pose
        self.set = set
        self.height = height
        self.mode = mode
        self.clicks = clicks
    }

    var body: some View {
        Group {
            if let set {
                picture(still: set.still)
            } else {
                ClaudeUsageMascot(pose: pose, height: height)
            }
        }
        // The pictures face right; on the island the mascot faces left.
        .scaleEffect(x: -1)
        .task(id: playback) {
            guard !Task.isCancelled else { return }
            guard playback.canAnimate, let set else {
                playing = nil
                return
            }
            await ClaudeUsageMascotPlayback.play(mode, set: set) { frame in
                playing = frame
            } sleep: { duration in
                try await Task.sleep(for: duration)
            }
        }
        .accessibilityHidden(true)
    }

    private var playback: Playback {
        Playback(mode: mode, clicks: clicks, canAnimate: isVisible && !reduceMotion, isLoaded: set != nil)
    }

    /// Takes the still figure's room; a larger pose draws beyond it, placed as on the shared canvas.
    private func picture(still: ClaudeUsageMascotFrames) -> some View {
        let scale = height / still.box.height
        let visibleFrame = playback.canAnimate ? playing : nil
        let frames = visibleFrame?.frames ?? still
        let index = visibleFrame?.index ?? 0
        let image = frames.images.indices.contains(index) ? frames.images[index] : frames.images[0]
        return Color.clear
            .frame(width: still.box.width * scale, height: height)
            .overlay(alignment: .bottom) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.medium)
                    .frame(width: frames.box.width * scale, height: frames.box.height * scale)
                    .fixedSize()
                    // The laptop it types on is drawn in black; a light rim keeps it off the black island.
                    .shadow(color: .white.opacity(mode == .compactHover ? 0.9 : 0), radius: 0.7)
                    .offset(
                        x: (frames.box.midX - still.box.midX) * scale,
                        y: (frames.box.maxY - still.box.maxY) * scale
                    )
            }
            .opacity(pose == .sleeping ? 0.5 : 1)
    }
}

#if DEBUG
#Preview("Stand-in") {
    ClaudeUsagePlayingMascot(pose: .working, set: nil, height: 22)
        .padding()
        .background(.black)
}
#endif

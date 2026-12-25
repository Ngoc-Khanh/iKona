import SwiftUI

/// Bars that dance while music plays and settle into dim dots when it pauses. They stop moving, at a
/// middle height, while their layer is not the one on screen or Reduce Motion is on.
public struct MusicWaveformView: View {
    private let isPlaying: Bool
    private let tint: Color
    private let barCount: Int
    private let barWidth: CGFloat
    private let barSpacing: CGFloat
    private let height: CGFloat
    /// Levels the dancing bars follow instead of their loop.
    private let feed: WaveformBars.Feed?
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Bars that dance to their own loop.
    public init(
        isPlaying: Bool, tint: Color = .white, barCount: Int = 4, barWidth: CGFloat = 3, barSpacing: CGFloat = 2,
        height: CGFloat = 14
    ) {
        self.init(isPlaying: isPlaying, tint: tint, barCount: barCount, barWidth: barWidth, barSpacing: barSpacing,
                  height: height, feed: nil)
    }

    init(
        isPlaying: Bool, tint: Color = .white, barCount: Int = 4, barWidth: CGFloat = 3, barSpacing: CGFloat = 2,
        height: CGFloat = 14, feed: WaveformBars.Feed?
    ) {
        self.isPlaying = isPlaying
        self.tint = tint
        self.barCount = barCount
        self.barWidth = barWidth
        self.barSpacing = barSpacing
        self.height = height
        self.feed = feed
    }

    public var body: some View {
        WaveformBars(
            motion: motion,
            tint: tint.opacity(isPlaying ? 1 : 0.5),
            barCount: barCount,
            barWidth: barWidth,
            barSpacing: barSpacing,
            height: height,
            // Only dancing bars listen, so a pause, a hidden island or Reduce Motion stops the capture.
            feed: motion == .dancing ? feed : nil
        )
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var motion: WaveformBars.Motion {
        guard isPlaying else { return .dots }
        return isVisible && !reduceMotion ? .dancing : .resting
    }
}

#if DEBUG
#Preview("Waveform") {
    HStack(spacing: 24) {
        MusicWaveformView(isPlaying: true)
        MusicWaveformView(isPlaying: false)
        MusicWaveformView(isPlaying: true, tint: .pink, barCount: 5, height: 20)
    }
    .padding()
    .background(.black)
}
#endif

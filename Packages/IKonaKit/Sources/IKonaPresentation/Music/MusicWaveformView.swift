import SwiftUI

/// Bars that dance while music plays and settle into dim dots when it pauses. They stop moving, at a
/// middle height, while their layer is not the one on screen or Reduce Motion is on.
struct MusicWaveformView: View {
    let isPlaying: Bool
    var tint: Color = .white
    var barCount = 4
    var barWidth: CGFloat = 3
    var barSpacing: CGFloat = 2
    var height: CGFloat = 14
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        WaveformBars(
            motion: motion,
            tint: tint.opacity(isPlaying ? 1 : 0.5),
            barCount: barCount,
            barWidth: barWidth,
            barSpacing: barSpacing,
            height: height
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

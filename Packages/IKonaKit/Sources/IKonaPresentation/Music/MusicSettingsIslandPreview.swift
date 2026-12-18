import IKonaDomain
import SwiftUI

/// The Music pane's preview: the compact player, with the quick peek's line below it while the peek is
/// on.
struct MusicSettingsIslandPreview: View {
    let quickPeek: MusicQuickPeek

    var body: some View {
        SettingsPreviewStage {
            if quickPeek.isEnabled {
                SettingsCompactIsland {
                    artwork
                } trailing: {
                    waveform
                } below: {
                    Text("Song Title · Artist", bundle: .module)
                }
            } else {
                SettingsCompactIsland { artwork } trailing: { waveform }
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0), value: quickPeek.isEnabled)
    }

    private var artwork: some View {
        MusicArtworkView(image: nil, artworkID: nil, songID: nil, size: 18, cornerRadius: 4)
    }

    private var waveform: some View {
        MusicWaveformView(isPlaying: true, tint: .pink, barWidth: 2, barSpacing: 1.5, height: 10)
    }
}

#Preview {
    VStack {
        MusicSettingsIslandPreview(quickPeek: .default)
        MusicSettingsIslandPreview(quickPeek: MusicQuickPeek(isEnabled: false, showsOnTrackChange: false, duration: .seconds(2)))
    }
    .padding()
    .frame(width: 520)
}

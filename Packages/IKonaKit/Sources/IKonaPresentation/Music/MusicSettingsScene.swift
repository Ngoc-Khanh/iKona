import IKonaDomain
import SwiftUI

/// The picture of a skipped song in one media key style, for the Music pane.
struct MusicSettingsScene: View {
    let style: MusicMediaKeyStyle

    var body: some View {
        SettingsScene {
            VStack(spacing: 9) {
                skipIsland
                SettingsSceneKey("⏭")
            }
        }
    }

    private var bars: some View {
        HStack(spacing: 1.5) {
            ForEach([4.0, 9, 6, 10, 5], id: \.self) { height in
                Capsule().fill(.pink).frame(width: 1.8, height: height)
            }
        }
    }

    @ViewBuilder private var skipIsland: some View {
        switch style {
        case .classic:
            SettingsSceneCompactIsland(width: 88) {
                SettingsSceneCover()
            } trailing: {
                bars
                Image(systemName: "forward.fill")
            }
        case .droplet:
            HStack(spacing: 4) {
                SettingsSceneCompactIsland(width: 64) { SettingsSceneCover() } trailing: { bars }
                Image(systemName: "forward.fill")
                    .font(.system(size: 7))
                    .frame(width: 20, height: 20)
                    .background(.black, in: .circle)
            }
        }
    }
}

#Preview {
    HStack {
        MusicSettingsScene(style: .classic)
        MusicSettingsScene(style: .droplet)
    }
    .padding()
}

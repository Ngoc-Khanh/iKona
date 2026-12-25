import SwiftUI

/// The picture of an island look in the Island pane.
struct IslandSettingsScene: View {
    let surface: SettingsIslandSurface

    var body: some View {
        SettingsScene(.vivid) {
            SettingsSceneTrack()
                .padding(.top, 5)
                .frame(width: 84, height: 42)
                .background {
                    SettingsIslandFill(surface: surface, outline: IslandShape(topCornerRadius: 3, bottomCornerRadius: 13))
                }
        }
    }
}

#Preview {
    HStack {
        ForEach(SettingsIslandSurface.allCases, id: \.self) { IslandSettingsScene(surface: $0) }
    }
    .padding()
}

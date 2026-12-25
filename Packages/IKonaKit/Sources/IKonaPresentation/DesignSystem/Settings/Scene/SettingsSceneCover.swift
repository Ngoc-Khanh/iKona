import SwiftUI

/// An album cover in a picture.
public struct SettingsSceneCover: View {
    private let size: CGFloat

    public init(size: CGFloat = 10) {
        self.size = size
    }

    public var body: some View {
        RoundedRectangle(cornerRadius: size / 4, style: .continuous)
            .fill(LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
    }
}

/// A cover with a title and artist, as the open player shows them, in a picture.
public struct SettingsSceneTrack: View {
    public init() {}

    public var body: some View {
        HStack(spacing: 6) {
            SettingsSceneCover(size: 14)
            VStack(alignment: .leading, spacing: 4) {
                SettingsSceneLine(width: 30)
                SettingsSceneLine(width: 20, opacity: 0.45)
            }
        }
    }
}

#Preview {
    HStack {
        SettingsScene(alignment: .center) { SettingsSceneCover(size: 24) }
        SettingsScene(alignment: .center) { SettingsSceneTrack() }
    }
    .padding()
}

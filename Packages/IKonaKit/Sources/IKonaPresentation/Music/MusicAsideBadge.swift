import SwiftUI

/// Music in the droplet: the artwork alone, as a rounded square.
struct MusicAsideBadge: View {
    private static let artworkSize: CGFloat = 20
    private static let cornerRadius: CGFloat = 5

    @State private var viewModel: MusicViewModel

    init(viewModel: MusicViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        tile
            .fill(.white.opacity(0.12))
            .overlay {
                if let artwork = viewModel.artworkImage {
                    Image(decorative: artwork, scale: 1).resizable().scaledToFill()
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(width: Self.artworkSize, height: Self.artworkSize)
            .clipShape(tile)
            .task { await viewModel.observe() }
    }
}

#if DEBUG
#Preview("Music aside badge") {
    MusicAsideBadge(viewModel: MusicPreviewSupport.viewModel(MusicPreviewSupport.playing))
        .padding()
        .background(.black)
}
#endif

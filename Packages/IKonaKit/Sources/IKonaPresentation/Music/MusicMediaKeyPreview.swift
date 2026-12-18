#if DEBUG
import IKonaDomain
import SwiftUI

/// Repeatable preview of both feedback styles on a top-attached island with a fake playback stream.
struct MusicMediaKeyPreview: View {
    private static let compactWidth: CGFloat = 296
    private static let compactHeight: CGFloat = 38
    private static let notchWidth: CGFloat = 220


    @State private var viewModel: MusicViewModel
    @State private var mediaKeyViewModel: MusicMediaKeyViewModel
    @State private var style: MusicMediaKeyStyle = .droplet
    @State private var songIndex = 0
    @State private var extent = IslandCompactExtent.zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let songs: AsyncStream<NowPlaying?>.Continuation
    private let keys: AsyncStream<MediaKey>.Continuation
    private let preferences: AsyncStream<MusicPreferences>.Continuation

    init() {
        let (songStream, songs) = AsyncStream<NowPlaying?>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let (keyStream, keys) = AsyncStream<MediaKey>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let (preferenceStream, preferences) = AsyncStream<MusicPreferences>.makeStream(bufferingPolicy: .bufferingNewest(1))
        self.songs = songs
        self.keys = keys
        self.preferences = preferences
        _viewModel = State(initialValue: MusicPreviewSupport.viewModel(observing: songStream))
        _mediaKeyViewModel = State(initialValue: MusicPreviewSupport.mediaKeyViewModel(
            observing: keyStream, preferences: preferenceStream
        ))
        songs.yield(MusicPreviewSupport.playing)
        preferences.yield(MusicPreferences(accessory: .shuffle, mediaKeyStyle: .droplet))
    }

    var body: some View {
        VStack(spacing: 16) {
            surface
                .frame(width: 430, height: 110, alignment: .top)
                .background(Color(red: 0.22, green: 0.31, blue: 0.42))
            HStack {
                Button { skip(.previousTrack) } label: { Text("Previous", bundle: .module) }
                Button { skip(.nextTrack) } label: { Text("Next", bundle: .module) }
                Picker(selection: $style) {
                    Text("Classic", bundle: .module).tag(MusicMediaKeyStyle.classic)
                    Text("Droplet", bundle: .module).tag(MusicMediaKeyStyle.droplet)
                } label: {
                    Text("Skip feedback", bundle: .module)
                }
                .labelsHidden()
                .fixedSize()
            }
        }
        .padding(16)
        .onChange(of: style) {
            preferences.yield(MusicPreferences(accessory: .shuffle, mediaKeyStyle: style))
        }
        .task {
            try? await Task.sleep(for: .milliseconds(800))
            if !Task.isCancelled, songIndex == 0 { skip(.nextTrack) }
        }
    }

    private var surface: some View {
        let width = Self.compactWidth
        let height = Self.compactHeight
        let sideWidth = (width - Self.notchWidth) / 2
        return IslandSurface(
            outline: IslandShape(topCornerRadius: 6, bottomCornerRadius: extent.bottom > 0 ? 18 : 10),
            width: width + extent.leading + extent.trailing, height: height + extent.bottom,
            compactWidth: width, compactHeight: height, horizontalScale: 1, verticalScale: 1, centerOffset: (extent.trailing - extent.leading) / 2,
            expansion: 0, cardTranslucency: 0, showsLiquidGlass: false, onBackdropFrameChange: { _, _ in },
            adornment: { adornment(height: height) }
        ) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .leading)
                        .padding(.leading, 7)
                        .frame(width: sideWidth)
                        .frame(width: sideWidth + extent.leading, alignment: .trailing)
                    Color.clear.frame(width: Self.notchWidth)
                    MusicCompactView(viewModel: viewModel, mediaKeyViewModel: mediaKeyViewModel, side: .trailing)
                        .padding(.trailing, 7)
                        .frame(width: sideWidth)
                        .frame(width: sideWidth + extent.trailing, alignment: .leading)
                }
                .frame(height: height)
                MusicPeekView(viewModel: viewModel)
                    .frame(height: extent.bottom, alignment: .top)
            }
        }
        .onPreferenceChange(IslandCompactExtentKey.self) { next in
            withAnimation(IslandAnimation.compactExtentChange(from: extent, to: next, reduceMotion: reduceMotion)) {
                extent = next
            }
        }
    }

    private func adornment(height: CGFloat) -> some View {
        Color.clear.frame(height: height)
            .overlay(alignment: .leading) {
                MusicMediaKeyView(viewModel: mediaKeyViewModel, musicViewModel: viewModel, key: .previousTrack).frame(width: 0)
            }
            .overlay(alignment: .trailing) {
                MusicMediaKeyView(viewModel: mediaKeyViewModel, musicViewModel: viewModel, key: .nextTrack).frame(width: 0)
            }
    }

    private func skip(_ key: MediaKey) {
        keys.yield(key)
        let tracks = [MusicPreviewSupport.playing.track,
                      Track(title: "Reunion", artist: "M83", album: nil, duration: nil),
                      Track(title: "Wait", artist: "M83", album: nil, duration: nil)]
        songIndex = (songIndex + (key == .nextTrack ? 1 : tracks.count - 1)) % tracks.count
        songs.yield(NowPlaying(track: tracks[songIndex], isPlaying: true, elapsed: .zero,
                               measuredAt: .now, playbackRate: 1, sourceBundleID: "com.apple.Music", artwork: nil))
    }
}

#Preview("Music — skip feedback at the notch") {
    MusicMediaKeyPreview()
}
#endif

import IKonaDomain

/// Values shared by the Music use case tests.
public enum MusicFixtures {
    public static func nowPlaying(title: String = "Song", isPlaying: Bool) -> NowPlaying {
        NowPlaying(
            track: Track(title: title, artist: "Artist", album: nil, duration: .seconds(200)),
            isPlaying: isPlaying,
            elapsed: .seconds(10),
            measuredAt: IslandFixtures.start,
            playbackRate: isPlaying ? 1 : 0,
            sourceBundleID: "com.example.player",
            artwork: nil
        )
    }
}

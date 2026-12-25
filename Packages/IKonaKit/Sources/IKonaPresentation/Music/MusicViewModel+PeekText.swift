extension MusicViewModel {
    /// "Title ∙ Artist", without the artist when the player reports none; `nil` when nothing plays.
    public var peekText: String? {
        guard let title = nowPlaying?.track.title else { return nil }
        return title + (peekDetail ?? "")
    }

    /// " ∙ Artist", the part of the peek after its title; `nil` when the player reports no artist. A YouTube
    /// channel's " - Topic" suffix is dropped.
    public var peekDetail: String? {
        let artist = nowPlaying?.track.artist?
            .replacingOccurrences(of: " - Topic", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let artist, !artist.isEmpty else { return nil }
        return " \u{2219} \(artist)"
    }
}

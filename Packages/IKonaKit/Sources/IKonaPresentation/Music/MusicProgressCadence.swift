import IKonaDomain

/// How often the player redraws its playback position: about once per pixel the bar moves. Redrawing more
/// often costs CPU for frames that look the same.
nonisolated enum MusicProgressCadence {
    /// Redraws a second. The slowest keeps the elapsed and remaining times current.
    private static let rates: ClosedRange<Double> = 4...15

    /// The time between redraws of a bar `pixels` wide, or `nil` while the position stands still. The rate
    /// is whole, so the times change at a steady pace, and does not depend on the current time, so it holds
    /// for the whole track.
    static func interval(for nowPlaying: NowPlaying?, pixels: Double) -> Duration? {
        guard let nowPlaying, nowPlaying.isPlaying else { return nil }
        var pixelsPerSecond = 0.0
        if let duration = nowPlaying.track.duration, duration > .zero, nowPlaying.playbackRate.isFinite {
            pixelsPerSecond = pixels * nowPlaying.playbackRate / (duration / .seconds(1))
        }
        let rate = min(max(pixelsPerSecond.rounded(.up), rates.lowerBound), rates.upperBound)
        return .seconds(1) / Int(rate)
    }
}

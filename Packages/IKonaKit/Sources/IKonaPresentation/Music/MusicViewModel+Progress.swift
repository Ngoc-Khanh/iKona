import Foundation

/// The playback position as the player shows it.
public extension MusicViewModel {
    func progress(at date: Date) -> Double? {
        nowPlaying?.progress(at: date)
    }

    /// "1:05" or "1:02:05"; `nil` when nothing is playing.
    func elapsedText(at date: Date) -> String? {
        nowPlaying.map { Self.timeText($0.elapsed(at: date)) }
    }

    /// "-2:10"; `nil` when nothing is playing or the duration is unknown.
    func remainingText(at date: Date) -> String? {
        guard let nowPlaying, let duration = nowPlaying.track.duration, duration > .zero else { return nil }
        return "-" + Self.timeText(duration - nowPlaying.elapsed(at: date))
    }

    private static func timeText(_ duration: Duration) -> String {
        let totalSeconds = max(Int(duration.components.seconds), 0)
        let hours = totalSeconds / 3_600
        let minutes = totalSeconds / 60 % 60
        let seconds = totalSeconds % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}

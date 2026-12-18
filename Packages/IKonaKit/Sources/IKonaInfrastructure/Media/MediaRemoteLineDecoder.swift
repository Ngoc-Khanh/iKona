import Foundation
import IKonaDomain

/// The MediaRemote helper's line protocol: JSON lines in, command lines out. Pure, unit-tested.
///
/// The helper sends artwork only when its identity changes, so the decoder caches the last artwork and
/// attaches it to later lines with the same `artworkID`.
nonisolated struct MediaRemoteLineDecoder {
    enum Line: Equatable {
        case nowPlaying(NowPlaying)
        case none
    }

    private var cachedArtwork: Artwork?

    /// The decoded line; `nil` for a line that is not valid protocol, which callers skip.
    mutating func decode(_ data: Data) -> Line? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = object["type"] as? String
        else { return nil }
        switch type {
        case "none":
            cachedArtwork = nil
            return Line.none
        case "nowPlaying":
            return nowPlaying(from: object).map(Line.nowPlaying)
        default:
            return nil
        }
    }

    static func line(for command: PlaybackCommand) -> String {
        switch command {
        case .play: "play"
        case .pause: "pause"
        case .togglePlayPause: "toggle"
        case .nextTrack: "next"
        case .previousTrack: "previous"
        case .seek(let position): "seek \(position / .seconds(1))"
        case .setShuffleMode(let mode): "shuffle \(mode == .on ? ShuffleCode.songs : ShuffleCode.off)"
        case .setRepeatMode(let mode): "repeat \(repeatCode(for: mode))"
        }
    }

    /// MediaRemote's `MRMediaRemoteShuffleMode`. Shuffling albums counts as shuffling.
    private enum ShuffleCode {
        static let off = 1
        static let albums = 2
        static let songs = 3
    }

    /// MediaRemote's `MRMediaRemoteRepeatMode`.
    private enum RepeatCode {
        static let off = 1
        static let one = 2
        static let all = 3
    }

    private static func repeatCode(for mode: RepeatMode) -> Int {
        switch mode {
        case .off: RepeatCode.off
        case .one: RepeatCode.one
        case .all: RepeatCode.all
        }
    }

    private static func shuffleMode(from value: Any?) -> ShuffleMode? {
        switch value as? Int {
        case ShuffleCode.off: .off
        case ShuffleCode.albums, ShuffleCode.songs: .on
        default: nil
        }
    }

    private static func repeatMode(from value: Any?) -> RepeatMode? {
        switch value as? Int {
        case RepeatCode.off: .off
        case RepeatCode.one: .one
        case RepeatCode.all: .all
        default: nil
        }
    }

    private mutating func nowPlaying(from object: [String: Any]) -> NowPlaying? {
        guard let title = object["title"] as? String, !title.isEmpty else { return nil }
        let isPlaying = object["playing"] as? Bool ?? false
        let reportedRate = object["rate"] as? Double ?? (isPlaying ? 1 : 0)
        let duration = (object["duration"] as? Double).flatMap { $0 > 0 ? Duration.seconds($0) : nil }
        return NowPlaying(
            track: Track(
                title: title,
                artist: Self.nonEmpty(object["artist"]),
                album: Self.nonEmpty(object["album"]),
                duration: duration
            ),
            isPlaying: isPlaying,
            elapsed: .seconds(max(object["elapsed"] as? Double ?? 0, 0)),
            measuredAt: Date(timeIntervalSince1970: object["timestamp"] as? Double ?? Date().timeIntervalSince1970),
            playbackRate: isPlaying && reportedRate <= 0 ? 1 : reportedRate,
            sourceBundleID: Self.nonEmpty(object["bundleID"]),
            artwork: artwork(from: object),
            shuffleMode: Self.shuffleMode(from: object["shuffle"]),
            repeatMode: Self.repeatMode(from: object["repeat"])
        )
    }

    private mutating func artwork(from object: [String: Any]) -> Artwork? {
        guard let id = object["artworkID"] as? String else { return nil }
        if let encoded = object["artwork"] as? String, let data = Data(base64Encoded: encoded) {
            cachedArtwork = Artwork(id: id, data: data)
        }
        return cachedArtwork?.id == id ? cachedArtwork : nil
    }

    private static func nonEmpty(_ value: Any?) -> String? {
        guard let text = value as? String, !text.isEmpty else { return nil }
        return text
    }
}

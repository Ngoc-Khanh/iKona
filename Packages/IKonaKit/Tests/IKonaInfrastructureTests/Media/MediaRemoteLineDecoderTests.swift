import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("MediaRemoteLineDecoder")
struct MediaRemoteLineDecoderTests {
    private let artworkBytes = Data([0xFF, 0xD8, 0xFF])

    private func line(_ fields: [String: Any]) -> Data {
        var object: [String: Any] = [
            "type": "nowPlaying", "title": "Song", "artist": "Artist", "album": "Album",
            "duration": 200.0, "elapsed": 50.0, "timestamp": 1_000.0, "rate": 1.0, "playing": true,
            "bundleID": "com.example.player", "artworkID": "art-1",
        ]
        object.merge(fields) { _, new in new }
        return try! JSONSerialization.data(withJSONObject: object)
    }

    /// The session a line decodes to; `nil` for `none` or an invalid line.
    private func session(_ data: Data, with decoder: inout MediaRemoteLineDecoder) -> NowPlaying? {
        guard case .nowPlaying(let session) = decoder.decode(data) else { return nil }
        return session
    }

    @Test("a now-playing line becomes the session")
    func decodesSession() throws {
        var decoder = MediaRemoteLineDecoder()
        let artwork = artworkBytes.base64EncodedString()
        let decoded = decoder.decode(line(["artwork": artwork]))
        #expect(decoded == .nowPlaying(NowPlaying(
            track: Track(title: "Song", artist: "Artist", album: "Album", duration: .seconds(200)),
            isPlaying: true,
            elapsed: .seconds(50),
            measuredAt: Date(timeIntervalSince1970: 1_000),
            playbackRate: 1,
            sourceBundleID: "com.example.player",
            artwork: Artwork(id: "art-1", data: artworkBytes)
        )))
    }

    @Test("empty artist and album become nil, a missing duration stays nil")
    func emptyFields() throws {
        var decoder = MediaRemoteLineDecoder()
        var object: [String: Any] = ["type": "nowPlaying", "title": "Live", "artist": "", "album": "", "playing": false]
        object["timestamp"] = 5.0
        let data = try JSONSerialization.data(withJSONObject: object)
        let session = try #require(session(data, with: &decoder))
        #expect(session.track == Track(title: "Live", artist: nil, album: nil, duration: nil))
        #expect(session.elapsed == .zero)
        #expect(session.playbackRate == 0)
    }

    @Test("a playing session that reports rate zero advances at normal speed")
    func zeroRateWhilePlaying() throws {
        var decoder = MediaRemoteLineDecoder()
        let session = try #require(session(line(["rate": 0.0]), with: &decoder))
        #expect(session.playbackRate == 1)
    }

    @Test("a line without artwork keeps the cached artwork of the same identity only")
    func artworkCache() throws {
        var decoder = MediaRemoteLineDecoder()
        _ = decoder.decode(line(["artwork": artworkBytes.base64EncodedString()]))
        let same = try #require(session(line([:]), with: &decoder))
        let other = try #require(session(line(["artworkID": "art-2"]), with: &decoder))
        #expect(same.artwork == Artwork(id: "art-1", data: artworkBytes))
        #expect(other.artwork == nil)
    }

    @Test("a none line means nothing is playing and clears the artwork cache")
    func none() throws {
        var decoder = MediaRemoteLineDecoder()
        _ = decoder.decode(line(["artwork": artworkBytes.base64EncodedString()]))
        #expect(decoder.decode(Data(#"{"type":"none"}"#.utf8)) == MediaRemoteLineDecoder.Line.none)
        let session = try #require(session(line([:]), with: &decoder))
        #expect(session.artwork == nil)
    }

    @Test("malformed lines are ignored", arguments: ["", "not json", #"{"type":"nowPlaying"}"#, #"{"type":"other"}"#, "[1]"])
    func malformed(text: String) {
        var decoder = MediaRemoteLineDecoder()
        #expect(decoder.decode(Data(text.utf8)) == nil)
    }

    @Test("commands use the helper's line protocol")
    func commands() {
        #expect(MediaRemoteLineDecoder.line(for: .play) == "play")
        #expect(MediaRemoteLineDecoder.line(for: .pause) == "pause")
        #expect(MediaRemoteLineDecoder.line(for: .togglePlayPause) == "toggle")
        #expect(MediaRemoteLineDecoder.line(for: .nextTrack) == "next")
        #expect(MediaRemoteLineDecoder.line(for: .previousTrack) == "previous")
        #expect(MediaRemoteLineDecoder.line(for: .seek(to: .milliseconds(42_500))) == "seek 42.5")
        #expect(MediaRemoteLineDecoder.line(for: .setShuffleMode(.on)) == "shuffle 3")
        #expect(MediaRemoteLineDecoder.line(for: .setShuffleMode(.off)) == "shuffle 1")
        #expect(MediaRemoteLineDecoder.line(for: .setRepeatMode(.off)) == "repeat 1")
        #expect(MediaRemoteLineDecoder.line(for: .setRepeatMode(.one)) == "repeat 2")
        #expect(MediaRemoteLineDecoder.line(for: .setRepeatMode(.all)) == "repeat 3")
    }

    @Test("MediaRemote's shuffle codes: 1 off, 2 albums and 3 songs both shuffle", arguments: [
        (1, ShuffleMode.off), (2, .on), (3, .on),
    ])
    func shuffleMode(code: Int, mode: ShuffleMode) {
        var decoder = MediaRemoteLineDecoder()
        #expect(session(line(["shuffle": code]), with: &decoder)?.shuffleMode == mode)
    }

    @Test("MediaRemote's repeat codes: 1 off, 2 one, 3 all", arguments: [
        (1, RepeatMode.off), (2, .one), (3, .all),
    ])
    func repeatMode(code: Int, mode: RepeatMode) {
        var decoder = MediaRemoteLineDecoder()
        #expect(session(line(["repeat": code]), with: &decoder)?.repeatMode == mode)
    }

    @Test("missing or unknown mode codes leave the modes unreported")
    func unknownModes() {
        var decoder = MediaRemoteLineDecoder()
        let missing = session(line([:]), with: &decoder)
        #expect(missing?.shuffleMode == nil)
        #expect(missing?.repeatMode == nil)
        let unknown = session(line(["shuffle": 0, "repeat": 9]), with: &decoder)
        #expect(unknown?.shuffleMode == nil)
        #expect(unknown?.repeatMode == nil)
    }
}

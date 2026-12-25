import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("ScriptablePlayer")
struct ScriptablePlayerTests {
    @Test("only Music and Spotify are scripted")
    func players() {
        #expect(ScriptablePlayer(bundleID: "com.apple.Music") == .music)
        #expect(ScriptablePlayer(bundleID: "com.spotify.client") == .spotify)
        #expect(ScriptablePlayer(bundleID: "com.google.Chrome") == nil)
        #expect(ScriptablePlayer(bundleID: nil) == nil)
    }

    @Test("properties use each dictionary's codes")
    func propertyCodes() {
        #expect(ScriptablePlayer.music.shuffleProperty == fourCharCode("pShE"))
        #expect(ScriptablePlayer.music.repeatProperty == fourCharCode("pRpt"))
        #expect(ScriptablePlayer.spotify.shuffleProperty == fourCharCode("pShu"))
        #expect(ScriptablePlayer.spotify.repeatProperty == fourCharCode("pRep"))
        #expect(ScriptablePlayer.music.reportsRepeatOne)
        #expect(!ScriptablePlayer.spotify.reportsRepeatOne)
    }

    @Test("shuffle is a boolean for both players")
    func shuffle() {
        for player in [ScriptablePlayer.music, .spotify] {
            #expect(player.shuffleMode(from: NSAppleEventDescriptor(boolean: true)) == .on)
            #expect(player.shuffleMode(from: NSAppleEventDescriptor(boolean: false)) == .off)
            #expect(player.shuffleMode(from: NSAppleEventDescriptor(string: "yes")) == nil)
            #expect(player.descriptor(for: ShuffleMode.on).booleanValue)
        }
    }

    @Test("Music's repeat is an enumeration of off, one and all")
    func musicRepeat() {
        let player = ScriptablePlayer.music
        let cases: [(String, RepeatMode)] = [("kRpO", .off), ("kRp1", .one), ("kAll", .all)]
        for (code, mode) in cases {
            #expect(player.repeatMode(from: NSAppleEventDescriptor(enumCode: fourCharCode(code))) == mode)
            #expect(player.descriptor(for: mode).enumCodeValue == fourCharCode(code))
        }
        #expect(player.repeatMode(from: NSAppleEventDescriptor(enumCode: fourCharCode("kShS"))) == nil)
    }

    @Test("Spotify's repeat is a boolean meaning all")
    func spotifyRepeat() {
        let player = ScriptablePlayer.spotify
        #expect(player.repeatMode(from: NSAppleEventDescriptor(boolean: true)) == .all)
        #expect(player.repeatMode(from: NSAppleEventDescriptor(boolean: false)) == .off)
        #expect(player.descriptor(for: RepeatMode.all).booleanValue)
        #expect(!player.descriptor(for: RepeatMode.off).booleanValue)
    }

    @Test("a four-character code reads its characters big-endian")
    func fourCharacterCode() {
        #expect(fourCharCode("core") == 0x636F_7265)
    }
}

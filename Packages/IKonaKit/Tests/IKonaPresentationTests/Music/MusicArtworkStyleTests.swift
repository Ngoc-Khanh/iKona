import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Music artwork style")
struct MusicArtworkStyleTests {
    @Test("only the compact artwork grows for a peek")
    func peek() {
        #expect(MusicArtworkStyle(mode: .compact, isPeekShown: true, isPaused: false).peekScale == 1.4)
        #expect(MusicArtworkStyle(mode: .expanded, isPeekShown: true, isPaused: false).peekScale == 1)
    }

    @Test("paused artwork shrinks and dims in both modes", arguments: [IslandMode.compact, .expanded])
    func paused(mode: IslandMode) {
        let paused = MusicArtworkStyle(mode: mode, isPeekShown: false, isPaused: true)
        #expect(paused.scale == 0.85 && paused.opacity == 0.6)
        let playing = MusicArtworkStyle(mode: mode, isPeekShown: false, isPaused: false)
        #expect(playing.scale == 1 && playing.opacity == 1)
    }
}

import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Music waveform element")
struct MusicWaveformElementTests {
    @Test("the waveform makes way for play/pause only under the pointer in compact")
    func hiding() {
        #expect(MusicWaveformElement.isHidden(mode: .compact, hoverRegion: .trailing, hasSong: true))
        #expect(!MusicWaveformElement.isHidden(mode: .compact, hoverRegion: nil, hasSong: true))
        #expect(!MusicWaveformElement.isHidden(mode: .compact, hoverRegion: .trailing, hasSong: false))
        #expect(!MusicWaveformElement.isHidden(mode: .expanded, hoverRegion: .trailing, hasSong: true))
    }
}

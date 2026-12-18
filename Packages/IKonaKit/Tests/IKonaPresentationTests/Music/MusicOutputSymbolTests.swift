import IKonaDomain
@testable import IKonaPresentation
import Testing

@Suite("MusicOutputSymbol")
struct MusicOutputSymbolTests {
    @Test("each transport has its own symbol", arguments: [
        (AudioOutputTransport.builtIn, "macbook"),
        (.bluetooth, "headphones"),
        (.airPlay, "airplay.audio"),
        (.usb, "hifispeaker.fill"),
        (.display, "tv"),
        (.other, "speaker.wave.2.fill"),
    ])
    func transportSymbol(transport: AudioOutputTransport, name: String) {
        #expect(MusicOutputSymbol.device(transport) == name)
    }

    @Test("the output button shows the device in use")
    func buttonShowsDevice() {
        let headphones = AudioOutputDevice(id: "bt", name: "AirPods", transport: .bluetooth)

        #expect(MusicOutputSymbol.button(device: headphones, volume: 0) == "headphones")
    }

    @Test("without a known device the output button falls back to the volume level")
    func buttonFallsBackToVolume() {
        #expect(MusicOutputSymbol.button(device: nil, volume: 0) == "speaker.slash.fill")
    }

    @Test("the volume level, or a slash when silent", arguments: [
        (nil as Double?, "speaker.wave.2.fill"), (0, "speaker.slash.fill"), (0.2, "speaker.wave.1.fill"),
        (0.5, "speaker.wave.2.fill"), (0.9, "speaker.wave.3.fill"),
    ])
    func volumeSymbol(volume: Double?, name: String) {
        #expect(MusicOutputSymbol.volume(volume) == name)
    }
}

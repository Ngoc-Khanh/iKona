import IKonaDomain
import Testing

@Suite("AudioOutput")
struct AudioOutputTests {
    private let speakers = AudioOutputDevice(id: "built-in", name: "MacBook Pro Speakers", transport: .builtIn)
    private let headphones = AudioOutputDevice(id: "bt", name: "AirPods Pro", transport: .bluetooth)

    @Test("the current device is the one whose identifier is selected")
    func currentDevice() {
        let output = AudioOutput(devices: [speakers, headphones], currentDeviceID: "bt", volume: 0.5, isMuted: false)
        #expect(output.currentDevice == headphones)
    }

    @Test("an unknown or missing selection has no current device")
    func noCurrentDevice() {
        #expect(AudioOutput(devices: [speakers], currentDeviceID: "gone", volume: nil, isMuted: false).currentDevice == nil)
        #expect(AudioOutput(devices: [speakers], currentDeviceID: nil, volume: nil, isMuted: false).currentDevice == nil)
    }

    @Test("a muted device sounds silent whatever its volume")
    func audibleVolume() {
        #expect(AudioOutput(devices: [], currentDeviceID: nil, volume: 0.7, isMuted: true).audibleVolume == 0)
        #expect(AudioOutput(devices: [], currentDeviceID: nil, volume: 0.7, isMuted: false).audibleVolume == 0.7)
        #expect(AudioOutput(devices: [], currentDeviceID: nil, volume: nil, isMuted: false).audibleVolume == nil)
    }

    @Test("volume must lie between zero and one")
    func volumeRange() {
        #expect(AudioOutput.volumeRange == 0 ... 1)
    }
}

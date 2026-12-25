import CoreAudio
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("CoreAudioTransport")
struct CoreAudioTransportTests {
    @Test("CoreAudio transport types map to the domain's transports", arguments: [
        (kAudioDeviceTransportTypeBuiltIn, AudioOutputTransport.builtIn),
        (kAudioDeviceTransportTypeBluetooth, .bluetooth),
        (kAudioDeviceTransportTypeBluetoothLE, .bluetooth),
        (kAudioDeviceTransportTypeAirPlay, .airPlay),
        (kAudioDeviceTransportTypeUSB, .usb),
        (kAudioDeviceTransportTypeHDMI, .display),
        (kAudioDeviceTransportTypeDisplayPort, .display),
        (kAudioDeviceTransportTypeVirtual, .other),
        (kAudioDeviceTransportTypeAggregate, .other),
    ])
    func maps(code: UInt32, transport: AudioOutputTransport) {
        #expect(CoreAudioTransport.transport(for: code) == transport)
    }

    @Test("an unreported transport is other")
    func unknown() {
        #expect(CoreAudioTransport.transport(for: nil) == .other)
    }
}

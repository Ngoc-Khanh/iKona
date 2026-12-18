import CoreAudio
import IKonaDomain

/// Maps CoreAudio's `kAudioDevicePropertyTransportType` codes to `AudioOutputTransport`. Pure, unit-tested.
nonisolated enum CoreAudioTransport {
    static func transport(for code: UInt32?) -> AudioOutputTransport {
        switch code {
        case kAudioDeviceTransportTypeBuiltIn: .builtIn
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: .bluetooth
        case kAudioDeviceTransportTypeAirPlay: .airPlay
        case kAudioDeviceTransportTypeUSB: .usb
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort: .display
        default: .other
        }
    }
}

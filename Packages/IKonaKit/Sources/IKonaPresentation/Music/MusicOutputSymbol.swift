import IKonaDomain

/// SF Symbols for output devices and volume levels. Pure, unit-tested.
nonisolated enum MusicOutputSymbol {
    static func device(_ transport: AudioOutputTransport) -> String {
        switch transport {
        case .builtIn: "macbook"
        case .bluetooth: "headphones"
        case .airPlay: "airplay.audio"
        case .usb: "hifispeaker.fill"
        case .display: "tv"
        case .other: "speaker.wave.2.fill"
        }
    }

    /// The output button's symbol: the device in use, or the volume level while that device is unknown.
    static func button(device: AudioOutputDevice?, volume: Double?) -> String {
        device.map { self.device($0.transport) } ?? self.volume(volume)
    }

    /// A speaker with as many waves as the volume is loud; slashed when silent.
    static func volume(_ volume: Double?) -> String {
        guard let volume else { return "speaker.wave.2.fill" }
        switch volume {
        case ...0: return "speaker.slash.fill"
        case ..<0.34: return "speaker.wave.1.fill"
        case ..<0.67: return "speaker.wave.2.fill"
        default: return "speaker.wave.3.fill"
        }
    }
}

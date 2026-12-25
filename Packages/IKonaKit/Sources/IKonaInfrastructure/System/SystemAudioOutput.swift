import IKonaDomain

/// A synchronous view of the system's sound output, for adapters in other packages that need the current
/// device without observing changes. Wire formats stay inside IKonaInfrastructure.
public nonisolated enum SystemAudioOutput {
    /// The current output devices and volume, read now.
    public static func current() -> AudioOutput { CoreAudioDevices.output() }

    /// Whether the current output device has a volume that can be changed.
    public static func canSetVolume() -> Bool { CoreAudioDevices.canSetVolume() }

    /// Whether the current output device has a mute switch that can be changed.
    public static func canMute() -> Bool { CoreAudioDevices.canMute() }

    /// The current output device's volume (0...1) and mute state; `nil` when it has no readable volume.
    public static func volumeState() -> (level: Double, isMuted: Bool)? { CoreAudioDevices.volumeState() }

    /// Writes `level`, then the mute switch when the device has one. A level above zero does not unmute.
    public static func setVolumeState(level: Double, isMuted: Bool) throws(AudioOutputError) {
        try CoreAudioDevices.setVolumeState(level: level, isMuted: isMuted)
    }
}

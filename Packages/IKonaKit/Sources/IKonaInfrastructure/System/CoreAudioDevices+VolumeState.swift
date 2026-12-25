import CoreAudio
import IKonaDomain

/// The current output device's volume and mute switch, read and written together.
nonisolated extension CoreAudioDevices {
    /// Whether the current output device has a volume iKona can change.
    static func canSetVolume() -> Bool {
        guard let deviceID = defaultOutputDeviceID() else { return false }
        return volumeSelector(of: deviceID) != nil
    }

    /// Whether the current output device has a mute switch iKona can change.
    static func canMute() -> Bool {
        guard let deviceID = defaultOutputDeviceID() else { return false }
        return isSettable(kAudioDevicePropertyMute, scope: .output, of: deviceID)
    }

    /// The current output device's volume and mute state; `nil` when it has no readable volume.
    static func volumeState() -> (level: Double, isMuted: Bool)? {
        guard let deviceID = defaultOutputDeviceID(), let level = volume(of: deviceID) else { return nil }
        return (level, value(kAudioDevicePropertyMute, scope: .output, of: deviceID, as: UInt32.self) == 1)
    }

    /// Writes `level`, then the mute switch when the device has one. Unlike `setVolume(_:)`, a level above
    /// zero does not unmute by itself.
    static func setVolumeState(level: Double, isMuted: Bool) throws(AudioOutputError) {
        guard let deviceID = defaultOutputDeviceID(), let selector = volumeSelector(of: deviceID) else {
            throw .volumeUnavailable
        }
        try write(Float32(min(max(level, 0), 1)), to: selector, scope: .output, of: deviceID)
        guard isSettable(kAudioDevicePropertyMute, scope: .output, of: deviceID) else { return }
        let muteValue: UInt32 = isMuted ? 1 : 0
        if value(kAudioDevicePropertyMute, scope: .output, of: deviceID, as: UInt32.self) != muteValue {
            try write(muteValue, to: kAudioDevicePropertyMute, scope: .output, of: deviceID)
        }
    }

    private static func volumeSelector(of deviceID: AudioObjectID) -> AudioObjectPropertySelector? {
        [mainVolume, kAudioDevicePropertyVolumeScalar].first { isSettable($0, scope: .output, of: deviceID) }
    }
}

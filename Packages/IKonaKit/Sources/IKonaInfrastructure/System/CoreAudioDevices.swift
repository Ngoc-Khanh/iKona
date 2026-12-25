import AudioToolbox
import CoreAudio
import IKonaDomain

/// Reads and changes the system's output devices through the CoreAudio HAL. Every call blocks briefly,
/// so callers run it off the main actor.
nonisolated enum CoreAudioDevices {
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    /// The "virtual main volume" most devices offer: one value for all channels.
    static let mainVolume = kAudioHardwareServiceDeviceProperty_VirtualMainVolume
    /// The properties of the current device whose changes `CoreAudioOutputSource` listens for.
    static let observedDeviceProperties = [mainVolume, kAudioDevicePropertyVolumeScalar, kAudioDevicePropertyMute]
    /// The system properties whose changes `CoreAudioOutputSource` listens for.
    static let observedSystemProperties = [kAudioHardwarePropertyDevices, kAudioHardwarePropertyDefaultOutputDevice]

    static func output() -> AudioOutput {
        let currentID = defaultOutputDeviceID()
        return AudioOutput(
            devices: outputDeviceIDs().compactMap(device(for:)),
            currentDeviceID: currentID.flatMap { string(kAudioDevicePropertyDeviceUID, of: $0) },
            volume: currentID.flatMap(volume(of:)),
            isMuted: currentID.flatMap { value(kAudioDevicePropertyMute, scope: .output, of: $0, as: UInt32.self) } == 1
        )
    }

    static func defaultOutputDeviceID() -> AudioObjectID? {
        value(kAudioHardwarePropertyDefaultOutputDevice, of: system, as: AudioObjectID.self)
            .flatMap { $0 == kAudioObjectUnknown ? nil : $0 }
    }

    static func setVolume(_ volume: Double) throws(AudioOutputError) {
        guard let deviceID = defaultOutputDeviceID() else { throw .volumeUnavailable }
        let scalar = Float32(volume)
        let selector = [mainVolume, kAudioDevicePropertyVolumeScalar].first { isSettable($0, scope: .output, of: deviceID) }
        guard let selector else { throw .volumeUnavailable }
        try write(scalar, to: selector, scope: .output, of: deviceID)
        if volume > 0, isSettable(kAudioDevicePropertyMute, scope: .output, of: deviceID),
           value(kAudioDevicePropertyMute, scope: .output, of: deviceID, as: UInt32.self) == 1 {
            try write(UInt32(0), to: kAudioDevicePropertyMute, scope: .output, of: deviceID)
        }
    }

    static func selectDevice(uid: String) throws(AudioOutputError) {
        let deviceID = outputDeviceIDs().first { string(kAudioDevicePropertyDeviceUID, of: $0) == uid }
        guard let deviceID else { throw .deviceNotFound(id: uid) }
        try write(deviceID, to: kAudioHardwarePropertyDefaultOutputDevice, of: system)
    }

    static func address(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    // MARK: - Devices

    /// Visible devices with at least one output stream.
    private static func outputDeviceIDs() -> [AudioObjectID] {
        var address = address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: kAudioObjectUnknown, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids.filter { id in
            var streams = Self.address(kAudioDevicePropertyStreams, scope: .output)
            var streamsSize: UInt32 = 0
            let hasOutput = AudioObjectGetPropertyDataSize(id, &streams, 0, nil, &streamsSize) == noErr && streamsSize > 0
            return hasOutput && value(kAudioDevicePropertyIsHidden, of: id, as: UInt32.self) != 1
        }
    }

    private static func device(for id: AudioObjectID) -> AudioOutputDevice? {
        guard let uid = string(kAudioDevicePropertyDeviceUID, of: id) else { return nil }
        return AudioOutputDevice(
            id: uid,
            name: string(kAudioObjectPropertyName, of: id) ?? uid,
            transport: CoreAudioTransport.transport(for: value(kAudioDevicePropertyTransportType, of: id, as: UInt32.self))
        )
    }

    static func volume(of id: AudioObjectID) -> Double? {
        let scalar = value(mainVolume, scope: .output, of: id, as: Float32.self)
            ?? value(kAudioDevicePropertyVolumeScalar, scope: .output, of: id, as: Float32.self)
        return scalar.map { min(max(Double($0), 0), 1) }
    }

    // MARK: - Properties

    static func value<Value>(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        of object: AudioObjectID,
        as type: Value.Type
    ) -> Value? where Value: Numeric & BitwiseCopyable {
        var address = address(selector, scope: scope)
        guard AudioObjectHasProperty(object, &address) else { return nil }
        var value = Value.zero
        var size = UInt32(MemoryLayout<Value>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    private static func string(_ selector: AudioObjectPropertySelector, of object: AudioObjectID) -> String? {
        var address = address(selector)
        guard AudioObjectHasProperty(object, &address) else { return nil }
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }

    static func isSettable(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope,
        of object: AudioObjectID
    ) -> Bool {
        var address = address(selector, scope: scope)
        var settable: DarwinBoolean = false
        return AudioObjectHasProperty(object, &address)
            && AudioObjectIsPropertySettable(object, &address, &settable) == noErr
            && settable.boolValue
    }

    static func write<Value: BitwiseCopyable>(
        _ value: Value,
        to selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        of object: AudioObjectID
    ) throws(AudioOutputError) {
        var address = address(selector, scope: scope)
        var value = value
        let status = AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<Value>.size), &value)
        guard status == noErr else { throw .changeFailed }
    }
}

nonisolated extension AudioObjectPropertyScope {
    static let output = kAudioDevicePropertyScopeOutput
}

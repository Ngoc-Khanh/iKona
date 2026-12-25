import CoreAudio
import Foundation
import IKonaDomain
import os

/// A running tap on the sound of some processes: a process tap inside a private aggregate device whose
/// IO block keeps the newest samples. The sound stays audible. Releasing it stops the capture.
///
/// Creating one can block while macOS asks for System Audio Recording.
nonisolated final class AudioProcessTap: Sendable {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")

    let sampleRate: Double
    private let samples = LatestSamples(count: AudioSpectrumAnalyzer.sampleCount)
    private let tapID: AudioObjectID
    private let deviceID: AudioObjectID
    private let ioProcID: AudioDeviceIOProcID

    init?(bundleIDs: [String]) {
        let description = CATapDescription(stereoMixdownOfProcesses: [])
        description.bundleIDs = bundleIDs
        // Follows the app when its audio process is restarted.
        description.isProcessRestoreEnabled = true
        description.name = "iKona waveform"
        description.isPrivate = true
        description.muteBehavior = .unmuted

        var tapID = AudioObjectID(kAudioObjectUnknown)
        var status = AudioHardwareCreateProcessTap(description, &tapID)
        guard status == noErr, let sampleRate = Self.sampleRate(of: tapID) else {
            Self.logger.error("Creating the audio tap failed: \(status, privacy: .public)")
            if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID) }
            return nil
        }

        var deviceID = AudioObjectID(kAudioObjectUnknown)
        status = AudioHardwareCreateAggregateDevice(Self.aggregate(of: description.uuid) as CFDictionary, &deviceID)
        guard status == noErr else {
            Self.logger.error("Creating the tap device failed: \(status, privacy: .public)")
            AudioHardwareDestroyProcessTap(tapID)
            return nil
        }

        var ioProcID: AudioDeviceIOProcID?
        let samples = samples
        status = AudioDeviceCreateIOProcIDWithBlock(
            &ioProcID, deviceID, DispatchQueue(label: "dev.ngockhanh.iKona.audio-tap.io")
        ) { _, input, _, _, _ in
            let buffer = input.pointee.mBuffers
            guard let data = buffer.mData else { return }
            let count = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
            samples.append(
                UnsafeBufferPointer(start: data.assumingMemoryBound(to: Float.self), count: count),
                channels: Int(buffer.mNumberChannels)
            )
        }
        if status == noErr, let ioProcID { status = AudioDeviceStart(deviceID, ioProcID) }
        guard status == noErr, let ioProcID else {
            Self.logger.error("Starting the audio tap failed: \(status, privacy: .public)")
            if let ioProcID { AudioDeviceDestroyIOProcID(deviceID, ioProcID) }
            AudioHardwareDestroyAggregateDevice(deviceID)
            AudioHardwareDestroyProcessTap(tapID)
            return nil
        }

        self.sampleRate = sampleRate
        self.tapID = tapID
        self.deviceID = deviceID
        self.ioProcID = ioProcID
    }

    deinit {
        AudioDeviceStop(deviceID, ioProcID)
        AudioDeviceDestroyIOProcID(deviceID, ioProcID)
        AudioHardwareDestroyAggregateDevice(deviceID)
        AudioHardwareDestroyProcessTap(tapID)
    }

    /// The newest samples; `nil` when the tap delivered nothing since the last call.
    func takeSamples() -> [Float]? {
        samples.take()
    }

    private static func sampleRate(of tapID: AudioObjectID) -> Double? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var format = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        let status = AudioObjectGetPropertyData(tapID, &address, 0, nil, &size, &format)
        return status == noErr && format.mSampleRate > 0 ? format.mSampleRate : nil
    }

    static func aggregate(of tapUUID: UUID) -> [String: Any] {
        [
            kAudioAggregateDeviceNameKey: "iKona waveform",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapUIDKey: tapUUID.uuidString,
                kAudioSubTapDriftCompensationKey: true,
            ]],
        ]
    }
}

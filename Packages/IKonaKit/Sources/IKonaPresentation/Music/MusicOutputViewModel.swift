import IKonaApplication
import IKonaDomain
import Observation
import os

/// The system's sound output for the player's volume row: the devices on offer, the current one and its
/// volume. A dragged volume shows at once; while a change is on its way, later ones replace each other,
/// so only the latest reaches the system.
@Observable
public final class MusicOutputViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")

    public private(set) var output: AudioOutput?

    private var draftVolume: Double?
    private var pendingVolume: Double?
    private var isSendingVolume = false
    private let observeAudioOutputUseCase: any ObserveAudioOutputUseCase
    private let setOutputVolumeUseCase: any SetOutputVolumeUseCase
    private let selectOutputDeviceUseCase: any SelectOutputDeviceUseCase

    public init(
        observeAudioOutputUseCase: any ObserveAudioOutputUseCase,
        setOutputVolumeUseCase: any SetOutputVolumeUseCase,
        selectOutputDeviceUseCase: any SelectOutputDeviceUseCase
    ) {
        self.observeAudioOutputUseCase = observeAudioOutputUseCase
        self.setOutputVolumeUseCase = setOutputVolumeUseCase
        self.selectOutputDeviceUseCase = selectOutputDeviceUseCase
    }

    public var devices: [AudioOutputDevice] { output?.devices ?? [] }
    public var currentDevice: AudioOutputDevice? { output?.currentDevice }
    /// The volume as heard, between zero and one; `nil` when the device has no volume control.
    public var volume: Double? { output?.audibleVolume.map { draftVolume ?? $0 } }

    /// Follows the output until the calling task is cancelled. Run it from `.task`.
    public func observe() async {
        do {
            for await output in try await observeAudioOutputUseCase.execute().output {
                self.output = output
                // A report that arrives while a change is on its way may predate it.
                if !isSendingVolume { draftVolume = nil }
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing audio output failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Clamps to zero…one. Ignored when the device has no volume control.
    public func setVolume(_ volume: Double) async {
        guard output?.volume != nil else { return }
        let clamped = min(max(volume, AudioOutput.volumeRange.lowerBound), AudioOutput.volumeRange.upperBound)
        draftVolume = clamped
        pendingVolume = clamped
        guard !isSendingVolume else { return }
        isSendingVolume = true
        var failed = false
        while let next = pendingVolume {
            pendingVolume = nil
            do {
                try await setOutputVolumeUseCase.execute(SetOutputVolumeCommand(volume: next))
                failed = false
            } catch {
                failed = true
                Self.logger.error("Setting the volume failed: \(String(describing: error), privacy: .public)")
            }
        }
        isSendingVolume = false
        // After a success the draft stays until the output stream reports the applied volume.
        if failed { draftVolume = nil }
    }

    public func select(_ device: AudioOutputDevice) async {
        guard device.id != output?.currentDeviceID else { return }
        do {
            try await selectOutputDeviceUseCase.execute(SelectOutputDeviceCommand(deviceID: device.id))
        } catch {
            Self.logger.error("Selecting an output device failed: \(String(describing: error), privacy: .public)")
        }
    }
}

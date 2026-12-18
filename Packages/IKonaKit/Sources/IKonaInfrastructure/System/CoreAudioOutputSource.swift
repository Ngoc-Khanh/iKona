import CoreAudio
import Foundation
import IKonaDomain

/// The system's sound output through the CoreAudio HAL.
///
/// Event-driven: listeners on the system object (device list, default output) and on the current device
/// (volume, mute) are installed while at least one `outputChanges()` stream is subscribed, and removed
/// with the last one. CoreAudio calls block briefly, so all of them, and all mutable state, live on one
/// serial queue; that confinement is what makes the class `Sendable`.
nonisolated public final class CoreAudioOutputSource: AudioOutputSource, @unchecked Sendable {
    private let queue = DispatchQueue(label: "dev.ngockhanh.iKona.coreaudio", qos: .userInitiated)
    private var continuations: [Int: AsyncStream<AudioOutput>.Continuation] = [:]
    private var nextContinuationID = 0
    private var observedDeviceID: AudioObjectID?
    private var lastOutput: AudioOutput?
    /// CoreAudio removes a listener block by identity, so it is created once, in `init`.
    private var listener: AudioObjectPropertyListenerBlock?

    public init() {
        listener = { [weak self] _, _ in self?.refresh() }
    }

    deinit {
        continuations.values.forEach { $0.finish() }
    }

    public func outputChanges() async -> AsyncStream<AudioOutput> {
        let (stream, continuation) = AsyncStream.makeStream(of: AudioOutput.self, bufferingPolicy: .bufferingNewest(1))
        queue.async { [self] in
            let id = nextContinuationID
            nextContinuationID += 1
            if continuations.isEmpty { startObserving() }
            continuations[id] = continuation
            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                queue.async { self.removeContinuation(id) }
            }
            let output = lastOutput ?? CoreAudioDevices.output()
            lastOutput = output
            continuation.yield(output)
        }
        return stream
    }

    public func setVolume(_ volume: Double) async throws {
        try await perform { try CoreAudioDevices.setVolume(volume) }
    }

    public func selectDevice(id deviceID: String) async throws {
        try await perform { try CoreAudioDevices.selectDevice(uid: deviceID) }
    }

    private func perform(_ work: @escaping @Sendable () throws -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            queue.async {
                do {
                    try work()
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - Observation (on `queue`)

    private func startObserving() {
        guard let listener else { return }
        lastOutput = nil
        for selector in CoreAudioDevices.observedSystemProperties {
            var address = CoreAudioDevices.address(selector)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, queue, listener)
        }
        observeDevice(CoreAudioDevices.defaultOutputDeviceID())
    }

    private func stopObserving() {
        guard let listener else { return }
        for selector in CoreAudioDevices.observedSystemProperties {
            var address = CoreAudioDevices.address(selector)
            AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, queue, listener)
        }
        observeDevice(nil)
        lastOutput = nil
    }

    /// Moves the volume and mute listeners to `deviceID`.
    private func observeDevice(_ deviceID: AudioObjectID?) {
        guard deviceID != observedDeviceID, let listener else { return }
        for selector in CoreAudioDevices.observedDeviceProperties {
            var address = CoreAudioDevices.address(selector, scope: .output)
            if let observedDeviceID {
                AudioObjectRemovePropertyListenerBlock(observedDeviceID, &address, queue, listener)
            }
            if let deviceID {
                AudioObjectAddPropertyListenerBlock(deviceID, &address, queue, listener)
            }
        }
        observedDeviceID = deviceID
    }

    private func refresh() {
        guard !continuations.isEmpty else { return }
        observeDevice(CoreAudioDevices.defaultOutputDeviceID())
        let output = CoreAudioDevices.output()
        guard output != lastOutput else { return }
        lastOutput = output
        continuations.values.forEach { $0.yield(output) }
    }

    private func removeContinuation(_ id: Int) {
        continuations[id] = nil
        if continuations.isEmpty { stopObserving() }
    }
}

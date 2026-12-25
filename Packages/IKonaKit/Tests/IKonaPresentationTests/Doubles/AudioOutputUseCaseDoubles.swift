import IKonaApplication
import IKonaDomain
import Synchronization

/// Serves one output stream the test feeds with `send(_:)`.
final class StubObserveAudioOutputUseCase: ObserveAudioOutputUseCase {
    private let stream: AsyncStream<AudioOutput>
    private let continuation: AsyncStream<AudioOutput>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: AudioOutput.self)
    }

    func execute(_ command: Void) async throws -> ObserveAudioOutputResult {
        ObserveAudioOutputResult(output: stream)
    }

    func send(_ output: AudioOutput) {
        continuation.yield(output)
    }
}

/// Records every requested volume; fails them all once `failAll()` is called.
final class SpySetOutputVolumeUseCase: SetOutputVolumeUseCase {
    private let state = Mutex<(volumes: [Double], fails: Bool)>(([], false))

    var volumes: [Double] {
        state.withLock { $0.volumes }
    }

    func failAll() {
        state.withLock { $0.fails = true }
    }

    func execute(_ command: SetOutputVolumeCommand) async throws {
        let fails = state.withLock { state in
            state.volumes.append(command.volume)
            return state.fails
        }
        if fails { throw AudioOutputError.volumeUnavailable }
    }
}

/// Records every selected device; fails them all once `failAll()` is called.
final class SpySelectOutputDeviceUseCase: SelectOutputDeviceUseCase {
    private let state = Mutex<(deviceIDs: [String], fails: Bool)>(([], false))

    var deviceIDs: [String] {
        state.withLock { $0.deviceIDs }
    }

    func failAll() {
        state.withLock { $0.fails = true }
    }

    func execute(_ command: SelectOutputDeviceCommand) async throws {
        let fails = state.withLock { state in
            state.deviceIDs.append(command.deviceID)
            return state.fails
        }
        if fails { throw AudioOutputError.changeFailed }
    }
}

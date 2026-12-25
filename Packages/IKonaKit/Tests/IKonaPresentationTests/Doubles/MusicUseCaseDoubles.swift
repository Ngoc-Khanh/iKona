import IKonaApplication
import IKonaDomain
import Synchronization

/// Serves one now-playing stream the test feeds with `send(_:)`.
final class StubObserveNowPlayingUseCase: ObserveNowPlayingUseCase {
    private let stream: AsyncStream<NowPlaying?>
    private let continuation: AsyncStream<NowPlaying?>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: NowPlaying?.self)
    }

    func execute(_ command: Void) async throws -> ObserveNowPlayingResult {
        ObserveNowPlayingResult(nowPlaying: stream)
    }

    func send(_ nowPlaying: NowPlaying?) {
        continuation.yield(nowPlaying)
    }
}

/// Records every playback command; fails them all once `fails` is set.
final class SpySendPlaybackCommandUseCase: SendPlaybackCommandUseCase {
    private let state = Mutex<(commands: [PlaybackCommand], fails: Bool)>(([], false))

    var commands: [PlaybackCommand] {
        state.withLock { $0.commands }
    }

    func failAll() {
        state.withLock { $0.fails = true }
    }

    func execute(_ command: SendPlaybackCommandCommand) async throws {
        let fails = state.withLock { state in
            state.commands.append(command.command)
            return state.fails
        }
        if fails { throw MusicError.commandFailed }
    }
}

/// Serves one stream of music preferences the test feeds with `send(_:)`.
final class StubObserveMusicPreferencesUseCase: ObserveMusicPreferencesUseCase {
    private let stream: AsyncStream<MusicPreferences>
    private let continuation: AsyncStream<MusicPreferences>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: MusicPreferences.self)
    }

    func execute(_ command: Void) async throws -> ObserveMusicPreferencesResult {
        ObserveMusicPreferencesResult(preferences: stream)
    }

    func send(_ preferences: MusicPreferences) {
        continuation.yield(preferences)
    }
}

actor SpyUpdateMusicPreferencesUseCase: UpdateMusicPreferencesUseCase {
    private(set) var updates: [MusicPreferences] = []
    private var shouldFail = false

    func failUpdates() {
        shouldFail = true
    }

    func execute(_ command: UpdateMusicPreferencesCommand) async throws {
        updates.append(command.preferences)
        if shouldFail { throw MusicError.sourceUnavailable }
    }
}

/// Serves one stream of media key presses the test feeds with `press(_:)`.
final class StubObserveMediaKeysUseCase: ObserveMediaKeysUseCase {
    private let stream: AsyncStream<MediaKey>
    private let continuation: AsyncStream<MediaKey>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: MediaKey.self)
    }

    func execute(_ command: Void) async throws -> ObserveMediaKeysResult {
        ObserveMediaKeysResult(presses: stream)
    }

    func press(_ key: MediaKey) {
        continuation.yield(key)
    }
}

/// Serves one stream of access answers the test feeds with `send(_:)`.
final class StubObserveMediaKeyAccessUseCase: ObserveMediaKeyAccessUseCase {
    private let stream: AsyncStream<Bool>
    private let continuation: AsyncStream<Bool>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: Bool.self)
    }

    func execute(_ command: Void) async throws -> ObserveMediaKeyAccessResult {
        ObserveMediaKeyAccessResult(isGranted: stream)
    }

    func send(_ isGranted: Bool) {
        continuation.yield(isGranted)
    }
}

actor SpyRequestMediaKeyAccessUseCase: RequestMediaKeyAccessUseCase {
    private(set) var requestCount = 0

    func execute(_ command: Void) async throws {
        requestCount += 1
    }
}

/// Records the apps the player asked to open.
final class SpyOpenNowPlayingAppUseCase: OpenNowPlayingAppUseCase {
    private let state = Mutex<(bundleIDs: [String], fails: Bool)>(([], false))

    var bundleIDs: [String] {
        state.withLock { $0.bundleIDs }
    }

    func failAll() {
        state.withLock { $0.fails = true }
    }

    func execute(_ command: OpenNowPlayingAppCommand) async throws {
        let fails = state.withLock { state in
            state.bundleIDs.append(command.bundleID)
            return state.fails
        }
        if fails { throw MusicError.playerUnavailable }
    }
}

/// Serves one stream of audio levels the test feeds with `send(_:)`; records the tapped bundle IDs.
final class StubObserveAudioLevelsUseCase: ObserveAudioLevelsUseCase {
    private let stream: AsyncStream<AudioLevels?>
    private let continuation: AsyncStream<AudioLevels?>.Continuation
    private let requested = Mutex<[String]>([])

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: AudioLevels?.self)
    }

    var bundleIDs: [String] { requested.withLock { $0 } }

    func execute(_ command: ObserveAudioLevelsCommand) async throws -> ObserveAudioLevelsResult {
        requested.withLock { $0.append(command.bundleID) }
        return ObserveAudioLevelsResult(levels: stream)
    }

    func send(_ levels: AudioLevels?) {
        continuation.yield(levels)
    }

    func finish() {
        continuation.finish()
    }
}

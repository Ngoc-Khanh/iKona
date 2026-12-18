import Foundation
import IKonaDomain

/// Wraps another `NowPlayingSource` (MediaRemote) and fills in shuffle and repeat for players that do not
/// report them there, Music and Spotify, by asking the player with Apple Events (`PlayerModeScripting`).
///
/// Modes are read again whenever the wrapped source reports a change, the player posts that its state
/// changed, or a stream is subscribed (the player opening). Mode commands for those players go to the
/// player; everything else goes to the wrapped source. Until the user has decided on access the modes
/// read as off, so the accessory button shows and its first press asks; once access is denied they are
/// unknown and the button hides.
///
/// Spotify reports repeat as a boolean, so repeating one track is remembered after iKona sets it. When
/// Spotify refuses it (its command-line tool needs Premium), repeat goes off and only cycles off ↔ all
/// until iKona restarts. Marked `@MainActor` explicitly: conforming to the `Sendable` port would
/// otherwise make it nonisolated.
@MainActor
public final class AppleEventsNowPlayingSource: NowPlayingSource {
    private let base: any NowPlayingSource
    private let scripting: any PlayerModeScripting
    private var continuations: [Int: AsyncStream<NowPlaying?>.Continuation] = [:]
    private var nextContinuationID = 0
    private var baseTask: Task<Void, Never>?
    private var refreshTask: Task<Void, Never>?
    private var playerChangesTask: Task<Void, Never>?
    /// The latest session from the wrapped source, without the scripted modes.
    private var reported: NowPlaying?
    private var published: NowPlaying?
    private var modes: [ScriptablePlayer: PlayerModes] = [:]
    private var supportsRepeatOne: [ScriptablePlayer: Bool] = [:]
    /// The repeat mode iKona last set, for a player that cannot report `one`.
    private var rememberedRepeat: [ScriptablePlayer: RepeatMode] = [:]
    /// Players that refused to repeat one track.
    private var repeatOneRefused: Set<ScriptablePlayer> = []

    public convenience init(wrapping base: any NowPlayingSource) {
        self.init(wrapping: base, scripting: AppleEventsPlayerScripting())
    }

    init(wrapping base: any NowPlayingSource, scripting: any PlayerModeScripting) {
        self.base = base
        self.scripting = scripting
    }

    isolated deinit {
        baseTask?.cancel()
        refreshTask?.cancel()
        playerChangesTask?.cancel()
        continuations.values.forEach { $0.finish() }
    }

    public func nowPlayingChanges() async -> AsyncStream<NowPlaying?> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: NowPlaying?.self,
            bufferingPolicy: .bufferingNewest(1)
        )
        let id = nextContinuationID
        nextContinuationID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.removeContinuation(id) }
        }
        continuation.yield(published)
        if baseTask == nil {
            let base = base
            baseTask = Task { [weak self] in
                for await nowPlaying in await base.nowPlayingChanges() {
                    self?.receive(nowPlaying)
                }
            }
            let scripting = scripting
            playerChangesTask = Task { [weak self] in
                for await player in await scripting.playerChanges() {
                    self?.receivePlayerChange(player)
                }
            }
        } else {
            refreshModes()
        }
        return stream
    }

    public func send(_ command: PlaybackCommand) async throws {
        guard let player = ScriptablePlayer(bundleID: reported?.sourceBundleID) else {
            return try await base.send(command)
        }
        switch command {
        case .setShuffleMode(let mode):
            try await scripting.setShuffleMode(mode, of: player)
        case .setRepeatMode(let mode):
            try await setRepeatMode(mode, of: player)
        default:
            return try await base.send(command)
        }
        refreshTask?.cancel()
        await readState(of: player)
        publish(merged(reported))
    }

    private func setRepeatMode(_ mode: RepeatMode, of player: ScriptablePlayer) async throws {
        do {
            try await scripting.setRepeatMode(mode, of: player)
            rememberedRepeat[player] = player.reportsRepeatOne ? nil : mode
        } catch where mode == .one && !player.reportsRepeatOne {
            repeatOneRefused.insert(player)
            try await setRepeatMode(.off, of: player)
        }
    }

    private func receive(_ nowPlaying: NowPlaying?) {
        reported = nowPlaying
        publish(merged(nowPlaying))
        refreshModes()
    }

    private func receivePlayerChange(_ player: ScriptablePlayer) {
        guard player == ScriptablePlayer(bundleID: reported?.sourceBundleID) else { return }
        refreshModes()
    }

    private func refreshModes() {
        guard let player = ScriptablePlayer(bundleID: reported?.sourceBundleID) else { return }
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            await self?.readState(of: player)
            guard let self, !Task.isCancelled else { return }
            publish(merged(reported))
        }
    }

    private func readState(of player: ScriptablePlayer) async {
        let read = await readModes(of: player)
        let toolCanRepeatOne = await scripting.supportsRepeatOne(player)
        let canRepeatOne = toolCanRepeatOne && !repeatOneRefused.contains(player)
        guard !Task.isCancelled else { return }
        modes[player] = PlayerModes(shuffleMode: read.shuffleMode, repeatMode: repeatMode(read.repeatMode, of: player))
        supportsRepeatOne[player] = canRepeatOne
    }

    /// The read repeat mode, or `one` while iKona's remembered `one` is all a boolean `off` can mean.
    private func repeatMode(_ read: RepeatMode?, of player: ScriptablePlayer) -> RepeatMode? {
        if rememberedRepeat[player] == .one, read == .off { return .one }
        rememberedRepeat[player] = nil
        return read
    }

    private func readModes(of player: ScriptablePlayer) async -> PlayerModes {
        switch await scripting.permission(for: player) {
        case .granted:
            (try? await scripting.modes(of: player)) ?? PlayerModes()
        case .undetermined:
            PlayerModes(shuffleMode: .off, repeatMode: .off)
        case .denied:
            PlayerModes()
        }
    }

    /// The session with the player's own modes; until they are read, the modes MediaRemote reported.
    private func merged(_ nowPlaying: NowPlaying?) -> NowPlaying? {
        guard let nowPlaying, let player = ScriptablePlayer(bundleID: nowPlaying.sourceBundleID) else {
            return nowPlaying
        }
        let modes = modes[player]
            ?? PlayerModes(shuffleMode: nowPlaying.shuffleMode, repeatMode: nowPlaying.repeatMode)
        return NowPlaying(
            track: nowPlaying.track,
            isPlaying: nowPlaying.isPlaying,
            elapsed: nowPlaying.elapsed,
            measuredAt: nowPlaying.measuredAt,
            playbackRate: nowPlaying.playbackRate,
            sourceBundleID: nowPlaying.sourceBundleID,
            artwork: nowPlaying.artwork,
            shuffleMode: modes.shuffleMode,
            repeatMode: modes.repeatMode,
            supportsRepeatOne: supportsRepeatOne[player] ?? player.reportsRepeatOne
        )
    }

    private func publish(_ nowPlaying: NowPlaying?) {
        guard nowPlaying != published else { return }
        published = nowPlaying
        continuations.values.forEach { $0.yield(nowPlaying) }
    }

    private func removeContinuation(_ id: Int) {
        continuations.removeValue(forKey: id)
        guard continuations.isEmpty else { return }
        baseTask?.cancel()
        baseTask = nil
        refreshTask?.cancel()
        refreshTask = nil
        playerChangesTask?.cancel()
        playerChangesTask = nil
        reported = nil
        published = nil
    }
}

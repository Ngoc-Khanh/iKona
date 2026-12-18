import IKonaDomain
@testable import IKonaInfrastructure

/// Canned answers for one player at a time; records the modes it was asked to set. Like Spotify, it
/// reads repeating one track back as `off` for Spotify.
actor StubPlayerModeScripting: PlayerModeScripting {
    private(set) var permission: AutomationPermission = .granted
    private(set) var modes = PlayerModes(shuffleMode: .off, repeatMode: .off)
    private(set) var modeReads = 0
    private(set) var setCommands: [PlaybackCommand] = []
    private var supportsRepeatOne = true
    private var failsCommands = false
    private var refusesRepeatOne = false
    private var changeContinuations: [AsyncStream<ScriptablePlayer>.Continuation] = []

    func set(permission: AutomationPermission) { self.permission = permission }
    func set(modes: PlayerModes) { self.modes = modes }
    func set(supportsRepeatOne: Bool) { self.supportsRepeatOne = supportsRepeatOne }
    func failCommands() { failsCommands = true }
    func refuseRepeatOne() { refusesRepeatOne = true }

    /// What the player's change notification does.
    func postChange(of player: ScriptablePlayer) {
        changeContinuations.forEach { $0.yield(player) }
    }

    func permission(for player: ScriptablePlayer) -> AutomationPermission { permission }

    func modes(of player: ScriptablePlayer) throws -> PlayerModes {
        modeReads += 1
        return modes
    }

    func supportsRepeatOne(_ player: ScriptablePlayer) -> Bool { supportsRepeatOne }

    func setShuffleMode(_ mode: ShuffleMode, of player: ScriptablePlayer) throws {
        if failsCommands { throw MusicError.commandFailed }
        setCommands.append(.setShuffleMode(mode))
        modes.shuffleMode = mode
    }

    func setRepeatMode(_ mode: RepeatMode, of player: ScriptablePlayer) throws {
        if failsCommands || (refusesRepeatOne && mode == .one) { throw MusicError.commandFailed }
        setCommands.append(.setRepeatMode(mode))
        modes.repeatMode = mode == .one && !player.reportsRepeatOne ? .off : mode
    }

    func playerChanges() -> AsyncStream<ScriptablePlayer> {
        let (stream, continuation) = AsyncStream.makeStream(of: ScriptablePlayer.self)
        changeContinuations.append(continuation)
        return stream
    }
}

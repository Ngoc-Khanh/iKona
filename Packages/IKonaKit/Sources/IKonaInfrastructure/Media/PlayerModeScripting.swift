import IKonaDomain

/// Whether iKona may send Apple Events to a player (Privacy & Security › Automation).
nonisolated enum AutomationPermission: Sendable, Equatable {
    case granted
    /// The user has not been asked yet; sending a command asks.
    case undetermined
    /// Refused, or the player cannot be reached.
    case denied
}

/// A scriptable player's shuffle and repeat; `nil` where the player did not answer.
nonisolated struct PlayerModes: Sendable, Equatable {
    var shuffleMode: ShuffleMode?
    var repeatMode: RepeatMode?
}

/// How iKona talks to a scriptable player: Apple Events, Spotify's command-line tool and the player's
/// change notifications. A seam inside Infrastructure so `AppleEventsNowPlayingSource` can be tested
/// without the players; implemented by `AppleEventsPlayerScripting`.
nonisolated protocol PlayerModeScripting: Sendable {
    /// Checks access without asking the user.
    func permission(for player: ScriptablePlayer) async -> AutomationPermission
    /// Throws `MusicError`.
    func modes(of player: ScriptablePlayer) async throws -> PlayerModes
    /// Whether `setRepeatMode(.one, of:)` can work at all; Spotify needs its command-line tool.
    func supportsRepeatOne(_ player: ScriptablePlayer) async -> Bool
    /// Asks the user for access first if needed. Throws `MusicError`.
    func setShuffleMode(_ mode: ShuffleMode, of player: ScriptablePlayer) async throws
    /// Asks the user for access first if needed. Throws `MusicError`.
    func setRepeatMode(_ mode: RepeatMode, of player: ScriptablePlayer) async throws
    /// One element each time a player posts that its playback state changed; a new stream per call.
    func playerChanges() async -> AsyncStream<ScriptablePlayer>
}

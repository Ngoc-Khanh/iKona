/// How the music player looks, as chosen in Settings.
public struct MusicPreferences: Sendable, Equatable {
    public static let `default` = MusicPreferences(
        accessory: .shuffle, quickPeek: .default, showsMediaKeys: true, mediaKeyStyle: .classic,
        followsAudio: false
    )

    public var accessory: MusicAccessory
    public var quickPeek: MusicQuickPeek
    /// Whether pressing ⏮ or ⏭ on the keyboard shows that key beside the compact island.
    public var showsMediaKeys: Bool
    public var mediaKeyStyle: MusicMediaKeyStyle
    /// Whether the waveform follows the playing app's sound, which needs System Audio Recording.
    public var followsAudio: Bool

    public init(
        accessory: MusicAccessory,
        quickPeek: MusicQuickPeek = .default,
        showsMediaKeys: Bool = true,
        mediaKeyStyle: MusicMediaKeyStyle = .classic,
        followsAudio: Bool = false
    ) {
        self.accessory = accessory
        self.quickPeek = quickPeek
        self.showsMediaKeys = showsMediaKeys
        self.mediaKeyStyle = mediaKeyStyle
        self.followsAudio = followsAudio
    }
}

/// How the music player looks, as chosen in Settings.
public struct MusicPreferences: Sendable, Equatable {
    public static let `default` = MusicPreferences(
        accessory: .shuffle, quickPeek: .default, showsMediaKeys: true, mediaKeyStyle: .classic
    )

    public var accessory: MusicAccessory
    public var quickPeek: MusicQuickPeek
    /// Whether pressing ⏮ or ⏭ on the keyboard shows that key beside the compact island.
    public var showsMediaKeys: Bool
    public var mediaKeyStyle: MusicMediaKeyStyle

    public init(
        accessory: MusicAccessory,
        quickPeek: MusicQuickPeek = .default,
        showsMediaKeys: Bool = true,
        mediaKeyStyle: MusicMediaKeyStyle = .classic
    ) {
        self.accessory = accessory
        self.quickPeek = quickPeek
        self.showsMediaKeys = showsMediaKeys
        self.mediaKeyStyle = mediaKeyStyle
    }
}

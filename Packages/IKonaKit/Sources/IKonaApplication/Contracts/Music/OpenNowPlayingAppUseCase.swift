import IKonaDomain

public struct OpenNowPlayingAppCommand: Sendable, Equatable {
    /// The app that reported the session (`NowPlaying.sourceBundleID`).
    public let bundleID: String

    public init(bundleID: String) {
        self.bundleID = bundleID
    }
}

/// Brings the now-playing app to the front. Throws `MusicError.playerUnavailable`.
public protocol OpenNowPlayingAppUseCase: UseCase<OpenNowPlayingAppCommand, Void> {}

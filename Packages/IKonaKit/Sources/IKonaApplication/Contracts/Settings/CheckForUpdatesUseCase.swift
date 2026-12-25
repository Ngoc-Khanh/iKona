import IKonaDomain

public struct CheckForUpdatesCommand: Sendable, Equatable {
    public let currentVersion: AppVersion
    public let channel: ReleaseChannel

    public init(currentVersion: AppVersion, channel: ReleaseChannel) {
        self.currentVersion = currentVersion
        self.channel = channel
    }
}

public enum CheckForUpdatesResult: Sendable, Equatable {
    case upToDate
    case available(AppRelease)
}

/// Asks the release list whether a newer iKona than the running one is out on the build's channel.
/// Throws `UpdateCheckError`, or `CancellationError` when the calling task is cancelled.
public protocol CheckForUpdatesUseCase: UseCase<CheckForUpdatesCommand, CheckForUpdatesResult> {}

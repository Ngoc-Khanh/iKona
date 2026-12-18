import IKonaDomain

public struct DefaultCheckForUpdatesUseCase: CheckForUpdatesUseCase {
    private let releaseSource: any ReleaseSource

    public init(releaseSource: any ReleaseSource) { self.releaseSource = releaseSource }

    public func execute(_ command: CheckForUpdatesCommand) async throws -> CheckForUpdatesResult {
        let current = command.channel == .beta
            ? command.currentVersion.markedAsPrerelease("beta")
            : command.currentVersion
        let releases = try await releaseSource.releases()
        let candidates = releases.filter { release in
            command.channel == .beta || !(release.isPrerelease || release.version.isPrerelease)
        }
        guard let newest = candidates.max(by: { $0.version < $1.version }), current < newest.version else {
            return .upToDate
        }
        return .available(newest)
    }
}

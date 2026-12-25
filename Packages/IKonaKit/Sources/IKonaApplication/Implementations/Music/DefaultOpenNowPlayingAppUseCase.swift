import IKonaDomain

public struct DefaultOpenNowPlayingAppUseCase: OpenNowPlayingAppUseCase {
    private let appActivator: any AppActivator

    public init(appActivator: any AppActivator) {
        self.appActivator = appActivator
    }

    public func execute(_ command: OpenNowPlayingAppCommand) async throws {
        try await appActivator.activate(bundleID: command.bundleID)
    }
}

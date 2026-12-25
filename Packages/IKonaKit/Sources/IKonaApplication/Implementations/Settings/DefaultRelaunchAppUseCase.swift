import IKonaDomain

public struct DefaultRelaunchAppUseCase: RelaunchAppUseCase {
    private let appRelauncher: any AppRelauncher
    public init(appRelauncher: any AppRelauncher) { self.appRelauncher = appRelauncher }
    public func execute(_ command: Void) async throws {
        try await appRelauncher.relaunch()
    }
}

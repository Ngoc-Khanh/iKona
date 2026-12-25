import IKonaDomain

public struct DefaultLoadClaudeMascotUseCase: LoadClaudeMascotUseCase {
    private let claudeMascotSource: any ClaudeMascotSource

    public init(claudeMascotSource: any ClaudeMascotSource) {
        self.claudeMascotSource = claudeMascotSource
    }

    public func execute(_ command: Void) async throws -> LoadClaudeMascotResult {
        LoadClaudeMascotResult(artwork: await claudeMascotSource.artwork())
    }
}

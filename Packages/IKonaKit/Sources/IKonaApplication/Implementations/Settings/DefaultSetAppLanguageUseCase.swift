import IKonaDomain

public struct DefaultSetAppLanguageUseCase: SetAppLanguageUseCase {
    private let appLanguageRepository: any AppLanguageRepository
    public init(appLanguageRepository: any AppLanguageRepository) { self.appLanguageRepository = appLanguageRepository }
    public func execute(_ command: SetAppLanguageCommand) async throws {
        await appLanguageRepository.save(command.language)
    }
}

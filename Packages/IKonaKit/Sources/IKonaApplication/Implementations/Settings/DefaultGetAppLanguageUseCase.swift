import IKonaDomain

public struct DefaultGetAppLanguageUseCase: GetAppLanguageUseCase {
    private let appLanguageRepository: any AppLanguageRepository
    public init(appLanguageRepository: any AppLanguageRepository) { self.appLanguageRepository = appLanguageRepository }
    public func execute(_ command: Void) async throws -> GetAppLanguageResult {
        GetAppLanguageResult(language: await appLanguageRepository.load())
    }
}

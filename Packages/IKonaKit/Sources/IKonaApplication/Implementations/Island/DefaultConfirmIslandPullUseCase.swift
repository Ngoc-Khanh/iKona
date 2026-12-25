import IKonaDomain

public struct DefaultConfirmIslandPullUseCase: ConfirmIslandPullUseCase {
    private let hapticFeedbackPerformer: any HapticFeedbackPerformer
    private let islandPreferencesRepository: any IslandPreferencesRepository

    public init(
        hapticFeedbackPerformer: any HapticFeedbackPerformer,
        islandPreferencesRepository: any IslandPreferencesRepository
    ) {
        self.hapticFeedbackPerformer = hapticFeedbackPerformer
        self.islandPreferencesRepository = islandPreferencesRepository
    }

    public func execute(_ command: Void) async throws {
        guard await islandPreferencesRepository.load().playsHapticFeedback else { return }
        await hapticFeedbackPerformer.perform()
    }
}

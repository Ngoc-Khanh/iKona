import IKonaDomain

public struct DefaultUpdateLockScreenPreferencesUseCase: UpdateLockScreenPreferencesUseCase {
    private let repository: any LockScreenPreferencesRepository

    public init(repository: any LockScreenPreferencesRepository) { self.repository = repository }

    public func execute(_ command: UpdateLockScreenPreferencesCommand) async throws {
        await repository.save(command.preferences)
    }
}

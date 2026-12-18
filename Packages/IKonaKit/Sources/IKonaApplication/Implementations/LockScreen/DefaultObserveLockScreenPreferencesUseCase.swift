import IKonaDomain

public struct DefaultObserveLockScreenPreferencesUseCase: ObserveLockScreenPreferencesUseCase {
    private let repository: any LockScreenPreferencesRepository

    public init(repository: any LockScreenPreferencesRepository) { self.repository = repository }

    public func execute(_ command: Void) async throws -> ObserveLockScreenPreferencesResult {
        ObserveLockScreenPreferencesResult(preferences: await repository.changes())
    }
}

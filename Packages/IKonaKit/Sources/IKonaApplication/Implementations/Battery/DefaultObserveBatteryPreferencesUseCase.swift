import IKonaDomain

public struct DefaultObserveBatteryPreferencesUseCase: ObserveBatteryPreferencesUseCase {
    private let repository: any BatteryPreferencesRepository

    public init(repository: any BatteryPreferencesRepository) {
        self.repository = repository
    }

    public func execute(_ command: Void) async throws -> ObserveBatteryPreferencesResult {
        ObserveBatteryPreferencesResult(preferences: await repository.changes())
    }
}

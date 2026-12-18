import IKonaDomain

public struct DefaultUpdateBatteryPreferencesUseCase: UpdateBatteryPreferencesUseCase {
    private let repository: any BatteryPreferencesRepository

    public init(repository: any BatteryPreferencesRepository) {
        self.repository = repository
    }

    public func execute(_ command: UpdateBatteryPreferencesCommand) async throws {
        await repository.save(command.preferences)
    }
}

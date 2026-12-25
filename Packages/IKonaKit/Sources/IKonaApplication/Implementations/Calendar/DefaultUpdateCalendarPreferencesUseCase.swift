import IKonaDomain

public struct DefaultUpdateCalendarPreferencesUseCase: UpdateCalendarPreferencesUseCase {
    private let repository: any CalendarPreferencesRepository

    public init(repository: any CalendarPreferencesRepository) { self.repository = repository }

    public func execute(_ command: UpdateCalendarPreferencesCommand) async throws {
        await repository.save(command.preferences)
    }
}

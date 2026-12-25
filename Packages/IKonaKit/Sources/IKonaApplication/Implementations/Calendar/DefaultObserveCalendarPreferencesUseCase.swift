import IKonaDomain

public struct DefaultObserveCalendarPreferencesUseCase: ObserveCalendarPreferencesUseCase {
    private let repository: any CalendarPreferencesRepository

    public init(repository: any CalendarPreferencesRepository) { self.repository = repository }

    public func execute(_ command: Void) async throws -> ObserveCalendarPreferencesResult {
        ObserveCalendarPreferencesResult(preferences: await repository.changes())
    }
}

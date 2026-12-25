import IKonaDomain

public struct UpdateCalendarPreferencesCommand: Sendable, Equatable {
    public let preferences: CalendarPreferences

    public init(preferences: CalendarPreferences) { self.preferences = preferences }
}

public protocol UpdateCalendarPreferencesUseCase: UseCase<UpdateCalendarPreferencesCommand, Void> {}

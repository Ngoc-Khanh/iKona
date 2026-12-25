import IKonaDomain

public struct ObserveCalendarPreferencesResult: Sendable {
    public let preferences: AsyncStream<CalendarPreferences>

    public init(preferences: AsyncStream<CalendarPreferences>) { self.preferences = preferences }
}

public protocol ObserveCalendarPreferencesUseCase: UseCase<Void, ObserveCalendarPreferencesResult> {}

import IKonaDomain

public struct DefaultRequestCalendarAccessUseCase: RequestCalendarAccessUseCase {
    private let calendarEventSource: any CalendarEventSource

    public init(calendarEventSource: any CalendarEventSource) { self.calendarEventSource = calendarEventSource }

    public func execute(_ command: Void) async throws -> RequestCalendarAccessResult {
        RequestCalendarAccessResult(access: try await calendarEventSource.requestAccess())
    }
}

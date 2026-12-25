import IKonaDomain

public struct DefaultOpenCalendarLinkUseCase: OpenCalendarLinkUseCase {
    private let calendarOpener: any CalendarOpener

    public init(calendarOpener: any CalendarOpener) { self.calendarOpener = calendarOpener }

    public func execute(_ command: OpenCalendarLinkCommand) async throws {
        try await calendarOpener.open(command.link)
    }
}

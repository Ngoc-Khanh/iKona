import IKonaDomain

public struct OpenCalendarLinkCommand: Sendable, Equatable {
    public let link: CalendarLink

    public init(link: CalendarLink) { self.link = link }
}

/// Opens a call, an event or the privacy settings in another app.
public protocol OpenCalendarLinkUseCase: UseCase<OpenCalendarLinkCommand, Void> {}

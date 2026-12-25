import Foundation
import IKonaApplication
import IKonaDomain

#if DEBUG
@MainActor
enum CalendarPreviewSupport {
    private static let blue = CalendarColor(red: 0.04, green: 0.52, blue: 1)
    private static let green = CalendarColor(red: 0.19, green: 0.82, blue: 0.35)

    static func event(_ title: String = "Weekly team sync", in minutes: Double, isAllDay: Bool = false) -> CalendarEvent {
        CalendarEvent(itemID: title, calendarID: "work", title: title, start: .now + minutes * 60, end: .now + (minutes + 30) * 60,
                      isAllDay: isAllDay, color: minutes > 60 ? green : blue, location: "Meeting room 4",
                      callURL: URL(string: "https://meet.google.com/abc-defg-hij"))
    }

    static func viewModel(minutes: Double = 12) -> CalendarViewModel {
        let event = event(in: minutes)
        return CalendarViewModel(
            observeUpcomingEventUseCase: PreviewUpcomingUseCase(
                snapshot: .init(event: event, alert: event, alertActivityID: "preview", now: .now)
            ),
            observeCalendarPreferencesUseCase: PreviewPreferencesUseCase(), openCalendarLinkUseCase: PreviewOpenUseCase()
        )
    }

    static func pageViewModel(access: CalendarAccess = .granted) -> CalendarPageViewModel {
        CalendarPageViewModel(
            observeCalendarEventsUseCase: PreviewEventsUseCase(snapshot: .init(
                access: access,
                events: access == .granted ? [event(in: 12), event("Coffee with a friend", in: 150), event("Dinner", in: 1500)] : [],
                now: .now
            )),
            requestCalendarAccessUseCase: PreviewAccessUseCase(), openCalendarLinkUseCase: PreviewOpenUseCase()
        )
    }

    static func settingsViewModel() -> CalendarSettingsViewModel {
        CalendarSettingsViewModel(
            observeCalendarPreferencesUseCase: PreviewPreferencesUseCase(), updateCalendarPreferencesUseCase: PreviewUpdateUseCase(),
            observeEventCalendarsUseCase: PreviewCalendarsUseCase(snapshot: .init(access: .granted, calendars: [
                EventCalendar(id: "work", title: "Work", account: "iCloud", color: blue),
                EventCalendar(id: "home", title: "Home", account: "iCloud", color: green),
            ])),
            requestCalendarAccessUseCase: PreviewAccessUseCase(), openCalendarLinkUseCase: PreviewOpenUseCase()
        )
    }
}

private struct PreviewUpcomingUseCase: ObserveUpcomingEventUseCase {
    let snapshot: UpcomingEventSnapshot
    func execute(_ command: Void) async throws -> ObserveUpcomingEventResult { .init(snapshots: AsyncStream { $0.yield(snapshot) }) }
}

private struct PreviewEventsUseCase: ObserveCalendarEventsUseCase {
    let snapshot: CalendarEventsSnapshot
    func execute(_ command: ObserveCalendarEventsCommand) async throws -> ObserveCalendarEventsResult {
        .init(snapshots: AsyncStream { $0.yield(snapshot) })
    }
}

private struct PreviewCalendarsUseCase: ObserveEventCalendarsUseCase {
    let snapshot: EventCalendarsSnapshot
    func execute(_ command: Void) async throws -> ObserveEventCalendarsResult { .init(snapshots: AsyncStream { $0.yield(snapshot) }) }
}

private struct PreviewPreferencesUseCase: ObserveCalendarPreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveCalendarPreferencesResult { .init(preferences: AsyncStream { $0.yield(.default) }) }
}

private struct PreviewUpdateUseCase: UpdateCalendarPreferencesUseCase {
    func execute(_ command: UpdateCalendarPreferencesCommand) async throws {}
}

private struct PreviewAccessUseCase: RequestCalendarAccessUseCase {
    func execute(_ command: Void) async throws -> RequestCalendarAccessResult { .init(access: .granted) }
}

private struct PreviewOpenUseCase: OpenCalendarLinkUseCase {
    func execute(_ command: OpenCalendarLinkCommand) async throws {}
}
#endif

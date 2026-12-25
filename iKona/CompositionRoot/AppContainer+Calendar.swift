import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain
import IKonaInfrastructure

extension AppContainer {
    struct CalendarUseCases {
        let monitorCalendarUseCase: any MonitorCalendarUseCase
        let observeUpcomingEventUseCase: any ObserveUpcomingEventUseCase
        let observeCalendarEventsUseCase: any ObserveCalendarEventsUseCase
        let observeEventCalendarsUseCase: any ObserveEventCalendarsUseCase
        let observeCalendarPreferencesUseCase: any ObserveCalendarPreferencesUseCase
        let updateCalendarPreferencesUseCase: any UpdateCalendarPreferencesUseCase
        let requestCalendarAccessUseCase: any RequestCalendarAccessUseCase
        let openCalendarLinkUseCase: any OpenCalendarLinkUseCase

        init(
            calendarEventSource: any CalendarEventSource,
            calendarOpener: any CalendarOpener,
            timeProvider: any TimeProvider,
            island: AppContainer.IslandUseCases,
            userDefaults: sending UserDefaults
        ) {
            let repository = UserDefaultsCalendarPreferencesRepository(defaults: userDefaults)
            let store = UpcomingEventStore()
            monitorCalendarUseCase = DefaultMonitorCalendarUseCase(
                calendarEventSource: calendarEventSource,
                preferencesRepository: repository,
                store: store,
                timeProvider: timeProvider,
                presentIslandActivityUseCase: island.presentIslandActivityUseCase,
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase
            )
            observeUpcomingEventUseCase = DefaultObserveUpcomingEventUseCase(store: store)
            observeCalendarEventsUseCase = DefaultObserveCalendarEventsUseCase(
                calendarEventSource: calendarEventSource, preferencesRepository: repository, timeProvider: timeProvider
            )
            observeEventCalendarsUseCase = DefaultObserveEventCalendarsUseCase(calendarEventSource: calendarEventSource)
            observeCalendarPreferencesUseCase = DefaultObserveCalendarPreferencesUseCase(repository: repository)
            updateCalendarPreferencesUseCase = DefaultUpdateCalendarPreferencesUseCase(repository: repository)
            requestCalendarAccessUseCase = DefaultRequestCalendarAccessUseCase(calendarEventSource: calendarEventSource)
            openCalendarLinkUseCase = DefaultOpenCalendarLinkUseCase(calendarOpener: calendarOpener)
        }
    }

    /// The user's calendars, or in a debug build launched with `IKONA_SIMULATE_CALENDAR` pretend ones: the
    /// minutes until the next event (negative: it is on), or `ask` or `denied` for the states without access.
    static func makeCalendarEventSource(timeProvider: any TimeProvider) -> any CalendarEventSource {
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["IKONA_SIMULATE_CALENDAR"], !value.isEmpty {
            let access: CalendarAccess = switch value {
            case "ask": .notDetermined
            case "denied": .denied
            default: .granted
            }
            return SimulatedCalendarSource(access: access, minutes: Double(value) ?? 6, timeProvider: timeProvider)
        }
        #endif
        return EventKitCalendarSource()
    }
}

import IKonaApplication
import IKonaDomain
import Observation
import os

@Observable
public final class CalendarSettingsViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Calendar")

    public private(set) var preferences = CalendarPreferences.default
    public private(set) var isLoaded = false
    /// `nil` until known.
    public private(set) var access: CalendarAccess?
    public private(set) var calendars: [EventCalendar] = []

    private var confirmed = CalendarPreferences.default
    private let observeCalendarPreferencesUseCase: any ObserveCalendarPreferencesUseCase
    private let updateCalendarPreferencesUseCase: any UpdateCalendarPreferencesUseCase
    private let observeEventCalendarsUseCase: any ObserveEventCalendarsUseCase
    private let requestCalendarAccessUseCase: any RequestCalendarAccessUseCase
    private let openCalendarLinkUseCase: any OpenCalendarLinkUseCase

    public init(
        observeCalendarPreferencesUseCase: any ObserveCalendarPreferencesUseCase,
        updateCalendarPreferencesUseCase: any UpdateCalendarPreferencesUseCase,
        observeEventCalendarsUseCase: any ObserveEventCalendarsUseCase,
        requestCalendarAccessUseCase: any RequestCalendarAccessUseCase,
        openCalendarLinkUseCase: any OpenCalendarLinkUseCase
    ) {
        self.observeCalendarPreferencesUseCase = observeCalendarPreferencesUseCase
        self.updateCalendarPreferencesUseCase = updateCalendarPreferencesUseCase
        self.observeEventCalendarsUseCase = observeEventCalendarsUseCase
        self.requestCalendarAccessUseCase = requestCalendarAccessUseCase
        self.openCalendarLinkUseCase = openCalendarLinkUseCase
    }

    /// The accounts in name order, each with its calendars in name order.
    var accounts: [(name: String, calendars: [EventCalendar])] {
        Dictionary(grouping: calendars, by: \.account)
            .map { ($0.key, $0.value.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }) }
            .sorted { $0.0.localizedStandardCompare($1.0) == .orderedAscending }
    }

    /// Whether the calendar is on and macOS does not let iKona read events; `false` until known.
    public var needsAccess: Bool {
        preferences.isEnabled && access != nil && access != .granted
    }

    /// What the Settings sidebar says about the feature.
    public var settingsStatus: SettingsPaneStatus? {
        SettingsPaneStatus(isLoaded: isLoaded, isEnabled: preferences.isEnabled, needsAccess: needsAccess)
    }

    public func observe() async {
        async let calendars: Void = observeCalendars()
        do {
            for await value in try await observeCalendarPreferencesUseCase.execute().preferences {
                confirmed = value
                preferences = value
                isLoaded = true
            }
        } catch {}
        await calendars
    }

    private func observeCalendars() async {
        do {
            for await snapshot in try await observeEventCalendarsUseCase.execute().snapshots {
                access = snapshot.access
                calendars = snapshot.calendars
            }
        } catch {}
    }

    public func setEnabled(_ value: Bool) async { await update { $0.isEnabled = value } }
    public func setShowsUpcomingEvent(_ value: Bool) async { await update { $0.showsUpcomingEvent = value } }
    public func setAlertsBeforeEvent(_ value: Bool) async { await update { $0.alertsBeforeEvent = value } }
    public func setAlertLeadMinutes(_ value: Int) async { await update { $0.alertLeadMinutes = value } }

    public func setCalendar(_ id: EventCalendar.ID, isShown: Bool) async {
        await update {
            if isShown { $0.hiddenCalendarIDs.remove(id) } else { $0.hiddenCalendarIDs.insert(id) }
        }
    }

    public func requestAccess() async {
        do {
            access = try await requestCalendarAccessUseCase.execute().access
        } catch {
            Self.logger.error("Asking for calendar access failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func openPrivacySettings() async {
        do {
            try await openCalendarLinkUseCase.execute(OpenCalendarLinkCommand(link: .privacySettings))
        } catch {
            Self.logger.error("Opening privacy settings failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func update(_ change: (inout CalendarPreferences) -> Void) async {
        guard isLoaded else { return }
        var next = preferences
        change(&next)
        preferences = next
        do {
            try await updateCalendarPreferencesUseCase.execute(UpdateCalendarPreferencesCommand(preferences: next))
        } catch {
            preferences = confirmed
        }
    }
}

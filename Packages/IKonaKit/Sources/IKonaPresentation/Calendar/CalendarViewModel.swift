import IKonaApplication
import IKonaDomain
import Observation
import os

/// The event the island announces, and whether the calendar is on.
@Observable
public final class CalendarViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Calendar")

    public private(set) var isEnabled = false
    /// The last event announced, kept after it leaves so the content stays drawn while the island closes.
    public private(set) var upcoming: UpcomingEventSnapshot?

    private let observeUpcomingEventUseCase: any ObserveUpcomingEventUseCase
    private let observeCalendarPreferencesUseCase: any ObserveCalendarPreferencesUseCase
    private let openCalendarLinkUseCase: any OpenCalendarLinkUseCase

    public init(
        observeUpcomingEventUseCase: any ObserveUpcomingEventUseCase,
        observeCalendarPreferencesUseCase: any ObserveCalendarPreferencesUseCase,
        openCalendarLinkUseCase: any OpenCalendarLinkUseCase
    ) {
        self.observeUpcomingEventUseCase = observeUpcomingEventUseCase
        self.observeCalendarPreferencesUseCase = observeCalendarPreferencesUseCase
        self.openCalendarLinkUseCase = openCalendarLinkUseCase
    }

    /// Follows the event and the preferences until the calling task is cancelled.
    public func observe() async {
        async let preferences: Void = observePreferences()
        do {
            for await snapshot in try await observeUpcomingEventUseCase.execute().snapshots {
                if let snapshot { upcoming = snapshot }
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing the next event failed: \(String(describing: error), privacy: .public)")
        }
        await preferences
    }

    private func observePreferences() async {
        do {
            for await preferences in try await observeCalendarPreferencesUseCase.execute().preferences {
                isEnabled = preferences.isEnabled
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing calendar preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    public func open(_ link: CalendarLink) async {
        do {
            try await openCalendarLinkUseCase.execute(OpenCalendarLinkCommand(link: link))
        } catch is CancellationError {
        } catch {
            Self.logger.error("Opening a calendar link failed: \(String(describing: error), privacy: .public)")
        }
    }
}

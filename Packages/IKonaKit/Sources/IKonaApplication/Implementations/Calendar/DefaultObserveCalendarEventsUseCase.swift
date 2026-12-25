import Foundation
import IKonaDomain

public struct DefaultObserveCalendarEventsUseCase: ObserveCalendarEventsUseCase {
    private let calendarEventSource: any CalendarEventSource
    private let preferencesRepository: any CalendarPreferencesRepository
    private let timeProvider: any TimeProvider

    public init(calendarEventSource: any CalendarEventSource, preferencesRepository: any CalendarPreferencesRepository,
                timeProvider: any TimeProvider) {
        self.calendarEventSource = calendarEventSource
        self.preferencesRepository = preferencesRepository
        self.timeProvider = timeProvider
    }

    public func execute(_ command: ObserveCalendarEventsCommand) async throws -> ObserveCalendarEventsResult {
        let source = calendarEventSource, timeProvider = timeProvider
        let changes = await source.changes()
        let preferenceChanges = await preferencesRepository.changes()
        let (triggers, trigger) = AsyncStream.makeStream(of: CalendarPreferences?.self)
        return ObserveCalendarEventsResult(snapshots: AsyncStream { continuation in
            let tasks = [
                Task { for await preferences in preferenceChanges { trigger.yield(preferences) } },
                Task { for await _ in changes { trigger.yield(nil) } },
                Task {
                    while !Task.isCancelled {
                        let seconds = timeProvider.now.timeIntervalSinceReferenceDate
                        let rest = 60 - seconds.truncatingRemainder(dividingBy: 60)
                        guard (try? await timeProvider.sleep(for: .seconds(rest))) != nil else { return }
                        trigger.yield(nil)
                    }
                },
                Task {
                    // The repository sends the current preferences first, so this waits for them.
                    var hidden: Set<EventCalendar.ID>?
                    for await preferences in triggers {
                        if let preferences { hidden = preferences.hiddenCalendarIDs }
                        guard let hidden else { continue }
                        let access = await source.access()
                        let events = access == .granted ? await source.events(in: command.interval) : []
                        continuation.yield(.init(
                            access: access, events: events.filter { !hidden.contains($0.calendarID) }, now: timeProvider.now
                        ))
                    }
                },
            ]
            continuation.onTermination = { _ in tasks.forEach { $0.cancel() } }
        })
    }
}

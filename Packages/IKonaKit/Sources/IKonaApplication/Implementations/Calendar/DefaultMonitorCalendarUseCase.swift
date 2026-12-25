import Foundation
import IKonaDomain

public struct DefaultMonitorCalendarUseCase: MonitorCalendarUseCase {
    static let upcomingActivityID = "calendar.upcoming"
    static let alertDuration = Duration.seconds(5)

    private let calendarEventSource: any CalendarEventSource
    private let preferencesRepository: any CalendarPreferencesRepository
    private let store: UpcomingEventStore
    private let timeProvider: any TimeProvider
    private let presentIslandActivityUseCase: any PresentIslandActivityUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase

    public init(
        calendarEventSource: any CalendarEventSource,
        preferencesRepository: any CalendarPreferencesRepository,
        store: UpcomingEventStore,
        timeProvider: any TimeProvider,
        presentIslandActivityUseCase: any PresentIslandActivityUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    ) {
        self.calendarEventSource = calendarEventSource
        self.preferencesRepository = preferencesRepository
        self.store = store
        self.timeProvider = timeProvider
        self.presentIslandActivityUseCase = presentIslandActivityUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
    }

    public func execute(_ command: Void) async throws {
        let (triggers, trigger) = AsyncStream.makeStream(of: Trigger.self)
        let preferenceChanges = await preferencesRepository.changes()
        let calendarChanges = await calendarEventSource.changes()
        let producers = [
            Task { for await preferences in preferenceChanges { trigger.yield(.preferences(preferences)) } },
            Task { for await _ in calendarChanges { trigger.yield(.look) } },
        ]
        var state = State()

        func wait(_ duration: Duration, then next: Trigger) -> Task<Void, Never> {
            let timeProvider = timeProvider
            return Task {
                guard (try? await timeProvider.sleep(for: duration)) != nil else { return }
                trigger.yield(next)
            }
        }

        for await next in triggers {
            if Task.isCancelled { break }
            switch next {
            case .preferences(let preferences): state.preferences = preferences
            case .look: break
            case .alertExpired(let id):
                // The card stays while the pointer is on it, and so does its event in the store.
                if id == state.alertID {
                    state.alertID = nil
                    await dismiss(id, waitsForPointerExit: true)
                }
                continue
            }
            guard let preferences = state.preferences else { continue }
            state.nextLook?.cancel()
            guard preferences.isEnabled, await calendarEventSource.access() == .granted else {
                await clear(&state)
                continue
            }
            let now = timeProvider.now
            let events = await calendarEventSource.events(in: DateInterval(start: now, duration: UpcomingEventSchedule.horizon))
                .filter { !preferences.hiddenCalendarIDs.contains($0.calendarID) }
            let schedule = UpcomingEventSchedule(events: events, now: now, leadMinutes: preferences.alertLeadMinutes,
                                                 announced: state.announced)
            await showUpcoming(preferences.showsUpcomingEvent ? schedule.event : nil, now: now, state: &state)
            // Announced even with alerts off: turning them on is not a reason to announce at once.
            state.announced = state.announced.intersection(events.map(\.id)).union(schedule.due.map(\.id))
            // Two events at the same time make one alert, for the one that can be joined.
            if preferences.alertsBeforeEvent, let event = schedule.due.first(where: { $0.callURL != nil }) ?? schedule.due.first {
                let id = await showAlert(event, state: &state)
                state.alertTimer?.cancel()
                state.alertTimer = wait(Self.alertDuration, then: .alertExpired(id))
            }
            state.nextLook = wait(.seconds(max(schedule.nextCheck.timeIntervalSince(now), 1)), then: .look)
        }
        producers.forEach { $0.cancel() }
        state.nextLook?.cancel()
        await clear(&state)
        try Task.checkCancellation()
    }

    private func showUpcoming(_ event: CalendarEvent?, now: Date, state: inout State) async {
        // The snapshot first: the island draws the activity as soon as it is presented.
        var snapshot = state.snapshot ?? UpcomingEventSnapshot(now: now)
        // An event that ended stays, for the content still drawn while the island closes.
        snapshot.event = event ?? snapshot.event
        snapshot.now = now
        state.snapshot = snapshot
        await store.set(state.snapshot)
        guard state.showsUpcoming != (event != nil) else { return }
        state.showsUpcoming = event != nil
        if event != nil {
            // The oldest of the lowest priority, so anything else the island can show comes before it.
            await present(IslandActivity(id: Self.upcomingActivityID, kind: .calendar, priority: .background,
                                         startedAt: .distantPast))
        } else {
            await dismiss(Self.upcomingActivityID)
        }
    }

    private func showAlert(_ event: CalendarEvent, state: inout State) async -> String {
        let replaced = state.alertID
        state.alertCount += 1
        let id = "calendar.alert.\(state.alertCount)"
        state.alertID = id
        state.snapshot?.alert = event
        state.snapshot?.alertActivityID = id
        await store.set(state.snapshot)
        await present(IslandActivity(id: id, kind: .calendar, priority: .high, startedAt: timeProvider.now,
                                     alertStyle: .expanded))
        if let replaced { await dismiss(replaced) }
        return id
    }

    private func clear(_ state: inout State) async {
        state.alertTimer?.cancel()
        if let alertID = state.alertID { await dismiss(alertID) }
        if state.showsUpcoming { await dismiss(Self.upcomingActivityID) }
        state.alertID = nil
        state.showsUpcoming = false
        state.snapshot = nil
        await store.set(nil)
    }

    private func present(_ activity: IslandActivity) async {
        try? await presentIslandActivityUseCase.execute(PresentIslandActivityCommand(activity: activity))
    }

    private func dismiss(_ id: String, waitsForPointerExit: Bool = false) async {
        try? await dismissIslandActivityUseCase.execute(
            DismissIslandActivityCommand(activityID: id, waitsForPointerExit: waitsForPointerExit)
        )
    }

    private enum Trigger: Sendable {
        case preferences(CalendarPreferences)
        case look
        case alertExpired(String)
    }

    private struct State {
        var preferences: CalendarPreferences?
        var snapshot: UpcomingEventSnapshot?
        var showsUpcoming = false
        var alertID: String?
        var alertCount = 0
        var announced: Set<CalendarEvent.ID> = []
        var nextLook: Task<Void, Never>?
        var alertTimer: Task<Void, Never>?
    }
}

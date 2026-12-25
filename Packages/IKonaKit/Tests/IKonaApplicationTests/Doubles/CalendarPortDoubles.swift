import Foundation
import IKonaApplication
import IKonaDomain
import Synchronization

/// Time that stands still until a test moves it.
final class SteppedTimeProvider: TimeProvider {
    private struct Sleeper {
        let wake: Date
        let continuation: CheckedContinuation<Void, any Error>
    }

    private struct State {
        var now: Date
        var sleepers: [UUID: Sleeper] = [:]
    }

    private let state: Mutex<State>

    init(now: Date) { state = Mutex(State(now: now)) }

    var now: Date { state.withLock { $0.now } }
    var nextWake: Date? { state.withLock { $0.sleepers.values.map(\.wake).min() } }

    func sleep(for duration: Duration) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                // Checked under the lock, so a cancellation either sees this sleeper or is seen here.
                let isWaiting: Bool = state.withLock { state in
                    guard !Task.isCancelled else { return false }
                    state.sleepers[id] = Sleeper(wake: state.now + duration / .seconds(1), continuation: continuation)
                    return true
                }
                if !isWaiting { continuation.resume(throwing: CancellationError()) }
            }
        } onCancel: {
            let sleeper: Sleeper? = state.withLock { $0.sleepers.removeValue(forKey: id) }
            sleeper?.continuation.resume(throwing: CancellationError())
        }
    }

    func move(to date: Date) {
        let due: [Sleeper] = state.withLock { state in
            state.now = date
            let due = state.sleepers.filter { !(date < $0.value.wake) }
            for id in due.keys { state.sleepers[id] = nil }
            return Array(due.values)
        }
        for sleeper in due { sleeper.continuation.resume() }
    }
}

actor FakeCalendarEventSource: CalendarEventSource {
    private var currentAccess: CalendarAccess
    private var allEvents: [CalendarEvent]
    private let allCalendars: [EventCalendar]
    private var continuations: [AsyncStream<Void>.Continuation] = []

    init(access: CalendarAccess = .granted, events: [CalendarEvent] = [], calendars: [EventCalendar] = []) {
        currentAccess = access
        allEvents = events
        allCalendars = calendars
    }

    func access() -> CalendarAccess { currentAccess }

    func requestAccess() -> CalendarAccess {
        set(access: .granted)
        return .granted
    }

    func calendars() -> [EventCalendar] { allCalendars }

    func events(in interval: DateInterval) -> [CalendarEvent] {
        allEvents.filter { $0.end > interval.start && $0.start < interval.end }
    }

    func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self)
        continuations.append(continuation)
        return stream
    }

    func set(access: CalendarAccess? = nil, events: [CalendarEvent]? = nil) {
        currentAccess = access ?? currentAccess
        allEvents = events ?? allEvents
        continuations.forEach { $0.yield() }
    }
}

actor FakeCalendarPreferencesRepository: CalendarPreferencesRepository {
    private var value: CalendarPreferences
    private var continuations: [AsyncStream<CalendarPreferences>.Continuation] = []

    init(_ value: CalendarPreferences = .default) { self.value = value }

    func load() -> CalendarPreferences { value }

    func save(_ value: CalendarPreferences) {
        self.value = value
        continuations.forEach { $0.yield(value) }
    }

    func changes() -> AsyncStream<CalendarPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: CalendarPreferences.self)
        continuations.append(continuation)
        continuation.yield(value)
        return stream
    }
}

actor SpyCalendarOpener: CalendarOpener {
    private(set) var links: [CalendarLink] = []
    func open(_ link: CalendarLink) { links.append(link) }
}

/// The activities a feature has on the island.
actor SpyIslandActivities {
    private(set) var shown: [IslandActivity] = []
    private(set) var dismissals: [DismissIslandActivityCommand] = []

    func present(_ activity: IslandActivity) {
        shown.removeAll { $0.id == activity.id }
        shown.append(activity)
    }

    func dismiss(_ command: DismissIslandActivityCommand) {
        shown.removeAll { $0.id == command.activityID }
        dismissals.append(command)
    }

    nonisolated var present: any PresentIslandActivityUseCase { Present(activities: self) }
    nonisolated var dismiss: any DismissIslandActivityUseCase { Dismiss(activities: self) }

    private struct Present: PresentIslandActivityUseCase {
        let activities: SpyIslandActivities
        func execute(_ command: PresentIslandActivityCommand) async throws { await activities.present(command.activity) }
    }

    private struct Dismiss: DismissIslandActivityUseCase {
        let activities: SpyIslandActivities
        func execute(_ command: DismissIslandActivityCommand) async throws { await activities.dismiss(command) }
    }
}

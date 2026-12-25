import Foundation
import IKonaApplication
import IKonaDomain

final class StubObserveUpcomingEventUseCase: ObserveUpcomingEventUseCase {
    private let (stream, continuation) = AsyncStream.makeStream(of: UpcomingEventSnapshot?.self)
    func execute(_ command: Void) async throws -> ObserveUpcomingEventResult { .init(snapshots: stream) }
    func send(_ value: UpcomingEventSnapshot?) { continuation.yield(value) }
}

final class StubObserveCalendarPreferencesUseCase: ObserveCalendarPreferencesUseCase {
    private let (stream, continuation) = AsyncStream.makeStream(of: CalendarPreferences.self)
    func execute(_ command: Void) async throws -> ObserveCalendarPreferencesResult { .init(preferences: stream) }
    func send(_ value: CalendarPreferences) { continuation.yield(value) }
}

final class StubObserveEventCalendarsUseCase: ObserveEventCalendarsUseCase {
    private let (stream, continuation) = AsyncStream.makeStream(of: EventCalendarsSnapshot.self)
    func execute(_ command: Void) async throws -> ObserveEventCalendarsResult { .init(snapshots: stream) }
    func send(_ value: EventCalendarsSnapshot) { continuation.yield(value) }
}

/// Gives every observed month its own stream.
actor StubObserveCalendarEventsUseCase: ObserveCalendarEventsUseCase {
    private(set) var intervals: [DateInterval] = []
    private var continuation: AsyncStream<CalendarEventsSnapshot>.Continuation?

    func execute(_ command: ObserveCalendarEventsCommand) async throws -> ObserveCalendarEventsResult {
        let (stream, continuation) = AsyncStream.makeStream(of: CalendarEventsSnapshot.self)
        intervals.append(command.interval)
        self.continuation = continuation
        return ObserveCalendarEventsResult(snapshots: stream)
    }

    func send(_ value: CalendarEventsSnapshot) { continuation?.yield(value) }
}

struct CalendarUpdateFailure: Error {}

actor SpyUpdateCalendarPreferencesUseCase: UpdateCalendarPreferencesUseCase {
    private(set) var values: [CalendarPreferences] = []
    private var failsNext = false

    func failNext() { failsNext = true }

    func execute(_ command: UpdateCalendarPreferencesCommand) async throws {
        if failsNext {
            failsNext = false
            throw CalendarUpdateFailure()
        }
        values.append(command.preferences)
    }
}

struct StubRequestCalendarAccessUseCase: RequestCalendarAccessUseCase {
    var access = CalendarAccess.granted
    func execute(_ command: Void) async throws -> RequestCalendarAccessResult { .init(access: access) }
}

actor SpyOpenCalendarLinkUseCase: OpenCalendarLinkUseCase {
    private(set) var links: [CalendarLink] = []
    func execute(_ command: OpenCalendarLinkCommand) async throws { links.append(command.link) }
}

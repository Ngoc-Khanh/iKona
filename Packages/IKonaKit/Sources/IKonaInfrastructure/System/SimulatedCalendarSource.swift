#if DEBUG
import Foundation
import IKonaDomain
import Synchronization

/// Stands in for the user's calendar while designing the feature, so every state can be watched and
/// measured without their events. Debug builds only; the Composition Root picks it on request.
nonisolated public final class SimulatedCalendarSource: CalendarEventSource {
    private static let work = EventCalendar(id: "work", title: "Work", account: "iCloud", color: .init(red: 0.04, green: 0.52, blue: 1))
    private static let home = EventCalendar(id: "home", title: "Home", account: "iCloud", color: .init(red: 0.19, green: 0.82, blue: 0.35))
    private static let family = EventCalendar(id: "family", title: "Family", account: "Google", color: .init(red: 1, green: 0.62, blue: 0.04))

    private struct State {
        var access: CalendarAccess
        var continuations: [AsyncStream<Void>.Continuation] = []
    }

    private let state: Mutex<State>
    private let launch: Date
    private let next: Date

    /// `minutes` until the next event starts; negative for one that is on.
    public init(access: CalendarAccess, minutes: Double, timeProvider: any TimeProvider) {
        state = Mutex(State(access: access))
        launch = timeProvider.now
        next = timeProvider.now + minutes * 60
    }

    public func access() async -> CalendarAccess { state.withLock { $0.access } }

    public func requestAccess() async throws -> CalendarAccess {
        let continuations = state.withLock { state in
            state.access = .granted
            return state.continuations
        }
        continuations.forEach { $0.yield() }
        return .granted
    }

    public func calendars() async -> [EventCalendar] {
        await access() == .granted ? [Self.work, Self.home, Self.family] : []
    }

    public func events(in interval: DateInterval) async -> [CalendarEvent] {
        guard await access() == .granted else { return [] }
        let calendar = Calendar.current
        func day(_ offset: Int, _ hour: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: launch)) ?? launch
            return calendar.date(byAdding: .hour, value: hour, to: day) ?? day
        }
        func event(_ title: String, _ calendar: EventCalendar, _ start: Date, minutes: Double, isAllDay: Bool = false,
                   location: String? = nil, call: String? = nil) -> CalendarEvent {
            CalendarEvent(itemID: title, calendarID: calendar.id, title: title, start: start, end: start + minutes * 60,
                          isAllDay: isAllDay, color: calendar.color, location: location, callURL: call.flatMap(URL.init))
        }
        return [
            event("Weekly team sync", Self.work, next, minutes: 30, location: "Meeting room 4", call: "https://meet.google.com/abc-defg-hij"),
            event("Coffee with a friend", Self.home, next + 3 * 3600, minutes: 60, location: "Old Quarter"),
            event("Morning run", Self.home, next - 9000, minutes: 45),
            event("Holiday", Self.family, day(1, 0), minutes: 24 * 60, isAllDay: true),
            event("A long title that does not fit on one line of the agenda", Self.work, day(1, 10), minutes: 60),
            event("Lunch", Self.home, day(1, 12), minutes: 60),
            event("Interview", Self.work, day(1, 14), minutes: 45),
            event("Football", Self.home, day(1, 17), minutes: 90),
            event("Dinner", Self.family, day(1, 19), minutes: 120),
            event("Dentist", Self.home, day(4, 9), minutes: 45),
            event("Trip", Self.family, day(-12, 0), minutes: 3 * 24 * 60, isAllDay: true),
        ].filter { $0.end > interval.start && $0.start < interval.end }
    }

    public func changes() async -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self)
        state.withLock { $0.continuations.append(continuation) }
        return stream
    }
}
#endif

import AppKit
import EventKit
import IKonaDomain

/// The calendars and events of the user's Calendar app.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class EventKitCalendarSource: CalendarEventSource {
    private let reader = EventKitReader()
    private var continuations: [Int: AsyncStream<Void>.Continuation] = [:]
    private var nextID = 0
    private var observers: [(center: NotificationCenter, token: any NSObjectProtocol)] = []
    private var lastAccess: CalendarAccess?

    public init() {}

    isolated deinit {
        continuations.values.forEach { $0.finish() }
        observers.forEach { $0.center.removeObserver($0.token) }
    }

    public func access() async -> CalendarAccess {
        let access = EventKitEventMapper.access(from: EKEventStore.authorizationStatus(for: .event))
        lastAccess = access
        return access
    }

    public func requestAccess() async throws -> CalendarAccess {
        try await reader.requestAccess()
        // The store made before the answer goes on showing nothing until it is reset.
        await reader.reset()
        publish()
        return await access()
    }

    public func calendars() async -> [EventCalendar] {
        await access() == .granted ? await reader.calendars() : []
    }

    public func events(in interval: DateInterval) async -> [CalendarEvent] {
        await access() == .granted ? await reader.events(in: interval) : []
    }

    public func changes() async -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { @MainActor in self?.remove(id) } }
        startObserving()
        return stream
    }

    private func startObserving() {
        guard observers.isEmpty else { return }
        for name in [.EKEventStoreChanged, .NSSystemClockDidChange, .NSCalendarDayChanged, .NSSystemTimeZoneDidChange] as [Notification.Name] {
            observe(name, on: .default) { $0.publish() }
        }
        // Nothing tells an app that access was changed in System Settings, so look when the user leaves it.
        observe(NSWorkspace.didActivateApplicationNotification, on: NSWorkspace.shared.notificationCenter) { source in
            let known = source.lastAccess
            guard EventKitEventMapper.access(from: EKEventStore.authorizationStatus(for: .event)) != known else { return }
            Task {
                await source.reader.reset()
                source.publish()
            }
        }
    }

    private func observe(_ name: Notification.Name, on center: NotificationCenter,
                         action: @escaping @MainActor (EventKitCalendarSource) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
        observers.append((center, token))
    }

    private func publish() {
        continuations.values.forEach { $0.yield() }
    }

    private func remove(_ id: Int) {
        continuations[id] = nil
        guard continuations.isEmpty else { return }
        observers.forEach { $0.center.removeObserver($0.token) }
        observers = []
    }
}

/// Keeps the event store on one queue of its own: its queries block, and it is not `Sendable`.
private nonisolated final class EventKitReader: @unchecked Sendable {
    private let store = EKEventStore()
    private let queue = BlockingCallQueue(label: "dev.ngockhanh.iKona.calendar")

    func requestAccess() async throws {
        do {
            _ = try await store.requestFullAccessToEvents()
        } catch {
            throw CalendarError.accessRequestFailed
        }
    }

    func reset() async { _ = await queue.run { [self] in store.reset() } }

    func calendars() async -> [EventCalendar] {
        await queue.run { [self] in store.calendars(for: .event).map(EventKitEventMapper.calendar) } ?? []
    }

    func events(in interval: DateInterval) async -> [CalendarEvent] {
        await queue.run { [self] in
            let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: nil)
            return store.events(matching: predicate).compactMap(EventKitEventMapper.event)
        } ?? []
    }
}

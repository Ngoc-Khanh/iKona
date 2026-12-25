import IKonaDomain

public struct DefaultObserveEventCalendarsUseCase: ObserveEventCalendarsUseCase {
    private let calendarEventSource: any CalendarEventSource

    public init(calendarEventSource: any CalendarEventSource) { self.calendarEventSource = calendarEventSource }

    public func execute(_ command: Void) async throws -> ObserveEventCalendarsResult {
        let source = calendarEventSource
        let changes = await source.changes()
        return ObserveEventCalendarsResult(snapshots: AsyncStream { continuation in
            let task = Task {
                func publish() async {
                    let access = await source.access()
                    continuation.yield(.init(access: access, calendars: access == .granted ? await source.calendars() : []))
                }
                await publish()
                for await _ in changes { await publish() }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        })
    }
}

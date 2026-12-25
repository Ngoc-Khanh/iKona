import Foundation
import IKonaApplication
import IKonaDomain
import Observation
import os

/// The month on the page, the day picked in it and what there is to say about that day.
@Observable
public final class CalendarPageViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Calendar")

    private(set) var month: CalendarMonth
    /// `nil` in a month other than today's until a day is picked.
    private(set) var selectedDay: Date?
    /// The last events read. After a step to another month these are still the old month's, until its own arrive.
    private(set) var agenda: CalendarAgenda
    /// `nil` when the month of `agenda` has nothing to say.
    private(set) var notice: CalendarAgenda.Notice?
    private(set) var now: Date
    /// `nil` until the events of the first month arrive.
    private(set) var access: CalendarAccess?
    /// Whether `agenda` holds events that were read, of whichever month.
    private(set) var isAgendaLoaded = false
    /// Which way the month last changed: 1 is later, -1 earlier.
    private(set) var monthDirection = 1
    /// Whether the last change was made on the page, which moves to it. A page that opens is there at once.
    private(set) var isMoving = false
    /// Whether the user asked for all of the day's events. It stays on from day to day until the page opens again.
    private(set) var isListOpen = false

    /// The opening of the island the page last appeared in.
    @ObservationIgnored private var opening: Int?
    @ObservationIgnored let calendar: Calendar
    private let observeCalendarEventsUseCase: any ObserveCalendarEventsUseCase
    private let requestCalendarAccessUseCase: any RequestCalendarAccessUseCase
    private let openCalendarLinkUseCase: any OpenCalendarLinkUseCase
    @ObservationIgnored private let currentDate: () -> Date

    public init(
        observeCalendarEventsUseCase: any ObserveCalendarEventsUseCase,
        requestCalendarAccessUseCase: any RequestCalendarAccessUseCase,
        openCalendarLinkUseCase: any OpenCalendarLinkUseCase,
        calendar: Calendar = .autoupdatingCurrent,
        now: @escaping () -> Date = { Date() }
    ) {
        self.observeCalendarEventsUseCase = observeCalendarEventsUseCase
        self.requestCalendarAccessUseCase = requestCalendarAccessUseCase
        self.openCalendarLinkUseCase = openCalendarLinkUseCase
        self.calendar = calendar
        currentDate = now
        let date = now()
        let month = CalendarMonth(containing: date, calendar: calendar)
        self.now = date
        self.month = month
        selectedDay = calendar.startOfDay(for: date)
        agenda = CalendarAgenda(events: [], month: month, now: date, calendar: calendar)
    }

    var today: Date { calendar.startOfDay(for: now) }
    /// All events of the day the notice is about.
    var dayEvents: [CalendarEvent] { notice.map { agenda.events(on: $0.day) } ?? [] }
    /// A single event has nothing to list: it stays a notice.
    var isListing: Bool { isListOpen && dayEvents.count > 1 }
    /// Whether `agenda` is about `month`.
    private var isAgendaCurrent: Bool { agenda.month.start == month.start }

    /// Follows the events of the current month until the calling task is cancelled or the month changes.
    public func observe() async {
        let month = month
        do {
            let command = ObserveCalendarEventsCommand(interval: month.interval)
            var isFirst = true
            for await snapshot in try await observeCalendarEventsUseCase.execute(command).snapshots {
                guard !Task.isCancelled, month.start == self.month.start else { return }
                // The first one belongs to the page that opened or the step to this month; what changes later moves.
                if !isFirst { isMoving = true }
                isFirst = false
                show(snapshot)
            }
        } catch is CancellationError {
        } catch {
            Self.logger.error("Observing events failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// A new opening starts on today. One that an alert covered for a moment goes on where it was.
    func appear(opening: Int?) {
        isMoving = false
        guard opening == nil || opening != self.opening else { return }
        self.opening = opening
        showToday(isAnimated: false)
    }

    /// The page opens on today, whatever it showed last.
    func showToday(isAnimated: Bool) {
        now = currentDate()
        isMoving = isAnimated
        if !isAnimated { isListOpen = false }
        change(to: CalendarMonth(containing: now, calendar: calendar), selecting: today)
        if !isAnimated, !isAgendaCurrent {
            agenda = CalendarAgenda(events: [], month: month, now: now, calendar: calendar)
            isAgendaLoaded = false
            notice = nil
        }
    }

    func moveMonth(by months: Int) {
        let month = month.moved(by: months, calendar: calendar)
        isMoving = true
        change(to: month, selecting: month.contains(today) ? today : nil)
    }

    func select(_ day: Date) {
        isMoving = true
        selectedDay = day
        updateNotice()
    }

    /// Shows all of the day's events, or the one notice again.
    func setListOpen(_ isOpen: Bool) {
        isMoving = true
        isListOpen = isOpen
    }

    func requestAccess() async {
        do {
            access = try await requestCalendarAccessUseCase.execute().access
        } catch is CancellationError {
        } catch {
            Self.logger.error("Asking for calendar access failed: \(String(describing: error), privacy: .public)")
        }
    }

    func open(_ link: CalendarLink) async {
        do {
            try await openCalendarLinkUseCase.execute(OpenCalendarLinkCommand(link: link))
        } catch is CancellationError {
        } catch {
            Self.logger.error("Opening a calendar link failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func change(to month: CalendarMonth, selecting day: Date?) {
        if month.start != self.month.start { monthDirection = month.start > self.month.start ? 1 : -1 }
        self.month = month
        selectedDay = day
        updateNotice()
    }

    /// Leaves the notice of a month that was left as it is.
    private func updateNotice() {
        if isAgendaLoaded, isAgendaCurrent { notice = agenda.notice(selected: selectedDay) }
    }

    private func show(_ snapshot: CalendarEventsSnapshot) {
        let wasOnToday = selectedDay == today
        let previousDay = today
        now = snapshot.now
        access = snapshot.access
        agenda = CalendarAgenda(events: snapshot.events, month: month, now: now, calendar: calendar)
        isAgendaLoaded = true
        // Midnight passed while the page was open.
        if wasOnToday, today != previousDay { selectedDay = month.contains(today) ? today : nil }
        updateNotice()
    }
}

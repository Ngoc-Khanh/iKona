import Foundation
import IKonaApplication
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("CalendarPageViewModel", .timeLimit(.minutes(1)))
struct CalendarPageViewModelTests {
    private final class Now { var date = Date.distantPast }

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.locale = Locale(identifier: "vi_VN")
        return calendar
    }()
    private let events = StubObserveCalendarEventsUseCase()
    private let opened = SpyOpenCalendarLinkUseCase()
    private let now = Now()

    private func date(_ day: Int, _ hour: Int = 0, month: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour)) ?? .distantPast
    }

    private func event(_ title: String, _ day: Int, _ hour: Int) -> CalendarEvent {
        CalendarEvent(itemID: title, calendarID: "work", title: title, start: date(day, hour), end: date(day, hour + 1),
                      color: .init(red: 1, green: 0, blue: 0))
    }

    private func makeModel(access: CalendarAccess = .granted) -> CalendarPageViewModel {
        now.date = date(24, 10)
        return CalendarPageViewModel(
            observeCalendarEventsUseCase: events, requestCalendarAccessUseCase: StubRequestCalendarAccessUseCase(access: access),
            openCalendarLinkUseCase: opened, calendar: calendar, now: { [now] in now.date }
        )
    }

    /// Observes the shown month and delivers `list`, read at the current time.
    private func load(_ model: CalendarPageViewModel, _ list: [CalendarEvent] = []) async -> Task<Void, Never> {
        let count = await events.intervals.count
        let task = Task { await model.observe() }
        #expect(await eventually { await events.intervals.count > count })
        await events.send(.init(access: .granted, events: list, now: now.date))
        #expect(await eventually { isLoaded(model) })
        return task
    }

    private func isLoaded(_ model: CalendarPageViewModel) -> Bool {
        model.isAgendaLoaded && model.agenda.month == model.month
    }

    @Test("the page opens on today, with its next event")
    func opensOnNextEvent() async {
        let model = makeModel()
        #expect(!model.isAgendaLoaded && model.notice == nil && model.access == nil)
        let next = event("next", 24, 11)
        let task = await load(model, [event("past", 24, 8), next, event("other", 26, 9)])
        defer { task.cancel() }
        #expect(await events.intervals == [DateInterval(start: date(1), end: date(1, month: 13))])
        #expect(model.selectedDay == date(24))
        #expect(model.notice == .init(day: date(24), event: next, isFinished: false, moreCount: 0))
        #expect(!model.isMoving)
    }

    @Test("picking a day tells about it, with or without an event")
    func select() async {
        let model = makeModel()
        let task = await load(model, [event("a", 26, 9)])
        defer { task.cancel() }
        model.select(date(26))
        #expect(model.notice == .init(day: date(26), event: event("a", 26, 9), isFinished: false) && model.isMoving)
        model.select(date(28))
        #expect(model.notice == .init(day: date(28), event: nil, isFinished: false))
    }

    @Test("another month has no day picked and keeps the last notice until its own arrives; today brings the page back")
    func months() async {
        let model = makeModel()
        let first = await load(model, [event("a", 24, 11)])
        model.moveMonth(by: 1)
        first.cancel()
        #expect(model.month.start == date(1, month: 13))
        #expect(model.selectedDay == nil && !isLoaded(model) && model.isAgendaLoaded)
        #expect(model.notice?.event == event("a", 24, 11) && model.agenda.month.start == date(1))
        #expect(model.isMoving && model.monthDirection == 1)
        let second = await load(model)
        #expect(model.notice == nil && model.agenda.month == model.month)
        model.showToday(isAnimated: true)
        second.cancel()
        #expect(model.month.start == date(1))
        #expect(model.selectedDay == date(24) && !isLoaded(model))
        #expect(model.isMoving && model.monthDirection == -1)
        model.moveMonth(by: 1)
        model.moveMonth(by: -1)
        #expect(model.selectedDay == date(24))
    }

    @Test("the page opens without moving, and never on the notice of the month it was left on")
    func reopening() async {
        let model = makeModel()
        let first = await load(model, [event("a", 24, 11)])
        first.cancel()
        model.select(date(26))
        #expect(model.isMoving)
        model.showToday(isAnimated: false)
        #expect(!model.isMoving && isLoaded(model) && model.selectedDay == date(24))
        #expect(model.notice?.event == event("a", 24, 11))
        model.moveMonth(by: 1)
        model.showToday(isAnimated: false)
        #expect(!model.isMoving && isLoaded(model))
        model.moveMonth(by: 1)
        let second = await load(model, [])
        second.cancel()
        model.showToday(isAnimated: false)
        #expect(!model.isMoving && !model.isAgendaLoaded && model.notice == nil && model.agenda.month == model.month)
    }

    @Test("a month left and entered again before the other one loaded shows its notice at once")
    func returning() async {
        let model = makeModel()
        let task = await load(model, [event("a", 24, 11)])
        defer { task.cancel() }
        model.moveMonth(by: 1)
        model.moveMonth(by: -1)
        #expect(isLoaded(model) && model.monthDirection == -1)
        #expect(model.notice?.event == event("a", 24, 11))
    }

    @Test("events that arrive late for a month already left are dropped")
    func lateEvents() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        #expect(await eventually { await events.intervals.count == 1 })
        model.moveMonth(by: 1)
        await events.send(.init(access: .granted, events: [event("a", 24, 11)], now: now.date))
        await task.value
        #expect(!model.isAgendaLoaded && model.notice == nil)
    }

    @Test("an update moves on to the next event, and midnight to the new day")
    func updates() async {
        let model = makeModel()
        let list = [event("a", 24, 11), event("b", 24, 13)]
        let task = await load(model, list)
        defer { task.cancel() }
        #expect(model.notice?.event == list[0])
        now.date = date(24, 12)
        await events.send(.init(access: .granted, events: list, now: now.date))
        #expect(await eventually { model.notice?.event == list[1] })
        #expect(model.isMoving)
        now.date = date(25)
        await events.send(.init(access: .granted, events: [], now: now.date))
        #expect(await eventually { model.selectedDay == date(25) })
        #expect(model.notice == .init(day: date(25), event: nil, isFinished: false))
    }

    @Test("the day's list stays open from day to day, needs two events, and is closed when the page opens")
    func list() async {
        let model = makeModel()
        let past = event("past", 24, 8), next = event("next", 24, 11), pair = [event("a", 26, 9), event("b", 26, 11)]
        let task = await load(model, [past, next, event("alone", 25, 9)] + pair)
        defer { task.cancel() }
        #expect(!model.isListing && model.dayEvents == [past, next])
        model.setListOpen(true)
        #expect(model.isListing && model.isMoving)
        model.select(date(25))
        #expect(!model.isListing)
        model.select(date(26))
        #expect(model.isListing && model.dayEvents == pair)
        model.setListOpen(false)
        #expect(!model.isListing)
        model.setListOpen(true)
        model.showToday(isAnimated: true)
        #expect(model.isListing)
        model.showToday(isAnimated: false)
        #expect(!model.isListing && !model.isMoving)
    }

    @Test("a page an alert covered comes back as it was; a new opening starts on today")
    func openings() async {
        let model = makeModel()
        model.appear(opening: 1)
        let task = await load(model, [event("a", 26, 9), event("b", 26, 11)])
        defer { task.cancel() }
        model.select(date(26))
        model.setListOpen(true)
        model.appear(opening: 1)
        #expect(model.selectedDay == date(26) && model.isListing && !model.isMoving)
        model.appear(opening: 2)
        #expect(model.selectedDay == date(24) && !model.isListOpen)
        model.select(date(26))
        model.appear(opening: nil)
        #expect(model.selectedDay == date(24))
    }

    @Test("asking for access shows the answer, and links go out")
    func accessAndLinks() async {
        let model = makeModel(access: .denied)
        await model.requestAccess()
        #expect(model.access == .denied)
        await model.open(.privacySettings)
        #expect(await opened.links == [.privacySettings])
    }

    private func eventually(_ condition: @MainActor () async -> Bool) async -> Bool {
        for _ in 0..<400 {
            if await condition() { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return false
    }
}

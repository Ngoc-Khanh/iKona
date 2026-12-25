import IKonaApplication
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("CalendarSettingsViewModel", .timeLimit(.minutes(1)))
struct CalendarSettingsViewModelTests {
    private let preferences = StubObserveCalendarPreferencesUseCase()
    private let calendars = StubObserveEventCalendarsUseCase()
    private let update = SpyUpdateCalendarPreferencesUseCase()
    private let opened = SpyOpenCalendarLinkUseCase()

    private func makeModel() -> CalendarSettingsViewModel {
        CalendarSettingsViewModel(
            observeCalendarPreferencesUseCase: preferences, updateCalendarPreferencesUseCase: update,
            observeEventCalendarsUseCase: calendars, requestCalendarAccessUseCase: StubRequestCalendarAccessUseCase(),
            openCalendarLinkUseCase: opened
        )
    }

    private func calendar(_ id: String, _ title: String, _ account: String) -> EventCalendar {
        EventCalendar(id: id, title: title, account: account, color: .init(red: 0, green: 0, blue: 1))
    }

    @Test("changes wait until preferences have loaded")
    func ignoresChangesBeforeLoad() async {
        let model = makeModel()
        await model.setEnabled(false)
        #expect(model.preferences.isEnabled)
        #expect(await update.values.isEmpty)
    }

    @Test("each setting saves the whole preferences, and a failed save goes back")
    func savesSettings() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        preferences.send(.default)
        #expect(await eventually { model.isLoaded })

        await model.setShowsUpcomingEvent(false)
        await model.setAlertsBeforeEvent(false)
        await model.setAlertLeadMinutes(15)
        await model.setCalendar("work", isShown: false)
        await model.setCalendar("home", isShown: false)
        await model.setCalendar("home", isShown: true)
        await model.setEnabled(false)
        let expected = CalendarPreferences(isEnabled: false, showsUpcomingEvent: false, alertsBeforeEvent: false,
                                           alertLeadMinutes: 15, hiddenCalendarIDs: ["work"])
        #expect(model.preferences == expected)
        #expect(await update.values.last == expected)

        await update.failNext()
        await model.setEnabled(true)
        #expect(model.preferences == .default)
    }

    @Test("calendars are grouped by account, both in name order")
    func accounts() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        calendars.send(.init(access: .granted, calendars: [
            calendar("1", "Work", "iCloud"), calendar("2", "Team", "Google"), calendar("3", "Home", "iCloud"),
        ]))
        #expect(await eventually { model.access == .granted })
        #expect(model.accounts.map(\.name) == ["Google", "iCloud"])
        #expect(model.accounts.last?.calendars.map(\.title) == ["Home", "Work"])
    }

    @Test("access is asked for, or changed in System Settings")
    func access() async {
        let model = makeModel()
        await model.requestAccess()
        #expect(model.access == .granted)
        await model.openPrivacySettings()
        #expect(await opened.links == [.privacySettings])
    }

    private func eventually(_ condition: @MainActor () async -> Bool) async -> Bool {
        for _ in 0..<400 {
            if await condition() { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return false
    }

    @Test("the sidebar says when the calendar is off or lacks access")
    func settingsStatus() async {
        let model = makeModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        preferences.send(.default)
        #expect(await eventually { model.isLoaded })
        #expect(model.settingsStatus == nil, "unknown until macOS answers")
        calendars.send(.init(access: .denied, calendars: []))
        #expect(await eventually { model.settingsStatus == .needsAccess })
        calendars.send(.init(access: .notDetermined, calendars: []))
        #expect(await eventually { model.access == .notDetermined })
        #expect(model.settingsStatus == .needsAccess)
        await model.setEnabled(false)
        #expect(model.settingsStatus == .off)
        await model.setEnabled(true)
        calendars.send(.init(access: .granted, calendars: []))
        #expect(await eventually { model.settingsStatus == nil })
    }
}

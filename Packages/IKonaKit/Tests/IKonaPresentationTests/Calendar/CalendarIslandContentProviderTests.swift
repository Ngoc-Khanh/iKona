import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("CalendarIslandContentProvider", .timeLimit(.minutes(1)))
struct CalendarIslandContentProviderTests {
    private let upcoming = StubObserveUpcomingEventUseCase()
    private let preferences = StubObserveCalendarPreferencesUseCase()
    private let opened = SpyOpenCalendarLinkUseCase()

    private func activity(_ style: IslandAlertStyle? = nil) -> IslandActivity {
        IslandActivity(id: "calendar", kind: .calendar, priority: .high, startedAt: .distantPast, alertStyle: style)
    }

    private func makeModel() -> CalendarViewModel {
        CalendarViewModel(observeUpcomingEventUseCase: upcoming, observeCalendarPreferencesUseCase: preferences,
                          openCalendarLinkUseCase: opened)
    }

    @Test("the compact island waits for its event, and the page for the calendar to be on")
    func followsState() async {
        let model = makeModel()
        let provider = CalendarIslandContentProvider(viewModel: model, pageViewModel: CalendarPreviewSupport.pageViewModel())
        #expect(provider.compactEntryExtent(for: activity()) == nil)
        #expect(!provider.isPullPageAvailable)

        let task = Task { await model.observe() }
        defer { task.cancel() }
        let event = CalendarPreviewSupport.event(in: 12)
        upcoming.send(.init(event: event, now: .now))
        preferences.send(.default)
        #expect(await eventually { provider.compactEntryExtent(for: activity()) == .zero })
        #expect(await eventually { provider.isPullPageAvailable })

        upcoming.send(nil)
        var off = CalendarPreferences.default
        off.isEnabled = false
        preferences.send(off)
        #expect(await eventually { !provider.isPullPageAvailable })
        #expect(model.upcoming?.event == event)
    }

    @Test("an alert is a card of its own size without compact content; the month keeps the standard size")
    func sizes() {
        let provider = CalendarIslandContentProvider(viewModel: makeModel(), pageViewModel: CalendarPreviewSupport.pageViewModel())
        #expect(provider.compactEntryExtent(for: activity(.expanded)) == .zero)
        #expect(provider.expandedExtent(for: activity(.expanded)) == .init(leading: 42, trailing: 42, bottom: 62))
        #expect(provider.expandedExtent(for: activity()) == nil)
        #expect(provider.asideBadge(for: activity()) != nil)
    }

    @Test("a leaving alert keeps its own event when another one takes over")
    func alertHoldsItsEvent() {
        let first = UpcomingEventSnapshot(alert: CalendarPreviewSupport.event("a", in: 5), alertActivityID: "1", now: .now)
        let second = UpcomingEventSnapshot(alert: CalendarPreviewSupport.event("b", in: 5), alertActivityID: "2", now: .now)
        #expect(CalendarAlertView.snapshot(for: "1", latest: first, held: nil) == first)
        #expect(CalendarAlertView.snapshot(for: "1", latest: second, held: first) == first)
        #expect(CalendarAlertView.snapshot(for: "2", latest: second, held: first) == second)
        #expect(CalendarAlertView.snapshot(for: "3", latest: second, held: first) == nil)
    }

    @Test("links go out through the use case")
    func open() async {
        await makeModel().open(.privacySettings)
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

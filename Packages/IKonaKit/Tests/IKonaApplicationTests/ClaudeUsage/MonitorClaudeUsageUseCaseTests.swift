import IKonaDomain
import Foundation
import IKonaApplication
import Testing
import IKonaApplicationTestSupport

@Suite("MonitorClaudeUsageUseCase")
struct MonitorClaudeUsageUseCaseTests {
    private let activity = FakeClaudeActivitySource()
    private let present = SpyPresentIslandActivityUseCase()
    private let dismiss = SpyDismissIslandActivityUseCase()

    private func start(
        repository: FakeClaudeUsagePreferencesRepository = FakeClaudeUsagePreferencesRepository(),
        source: FakeClaudeUsageSource = FakeClaudeUsageSource(),
        time: AdvancingTimeProvider
    ) -> Task<Void, any Error> {
        let store = ClaudeUsageStore()
        let monitor = DefaultMonitorClaudeUsageUseCase(
            store: store,
            claudeUsagePreferencesRepository: repository,
            claudeActivitySource: activity,
            refreshClaudeUsageUseCase: DefaultRefreshClaudeUsageUseCase(
                store: store,
                claudeUsageSource: source,
                refreshPolicy: ClaudeUsageRefreshPolicy(),
                timeProvider: time
            ),
            refreshPolicy: ClaudeUsageRefreshPolicy(),
            alertPolicy: ClaudeUsageAlertPolicy(),
            timeProvider: time,
            presentIslandActivityUseCase: present,
            dismissIslandActivityUseCase: dismiss
        )
        return Task { try await monitor.execute() }
    }

    private func limit(_ used: Double) -> [ClaudeUsageLimit] {
        [ClaudeUsageLimit(window: .session, used: used, resetsAt: nil)]
    }

    @Test("activity presents the session in the background and reads once")
    func activityStartsSession() async {
        let source = FakeClaudeUsageSource([.success(.limits(limit(0.1)))])
        let time = AdvancingTimeProvider()
        let task = start(source: source, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)

        #expect(await waitUntil { time.requestedSleeps == [.seconds(60)] })
        #expect(await present.presented.map(\.id) == [ClaudeUsageActivityID.session])
        #expect(await present.presented.first?.priority == .background)
        #expect(await source.readCount == 1)
    }

    @Test("old activity is ignored")
    func oldActivity() async {
        let source = FakeClaudeUsageSource()
        let time = AdvancingTimeProvider()
        let task = start(source: source, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now - 600)
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await present.presented.isEmpty)
        #expect(await source.readCount == 0)
    }

    @Test("ten idle minutes dismiss the session")
    func idleEndsSession() async {
        let source = FakeClaudeUsageSource([.success(.limits(limit(0.1)))])
        let time = AdvancingTimeProvider(limit: 20)
        let task = start(source: source, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)

        #expect(await waitUntil { await dismiss.dismissedIDs == [ClaudeUsageActivityID.session] })
        #expect(time.requestedSleeps == Array(repeating: .seconds(60), count: 10))
        // Nothing was written after the first reading, so there was nothing new to read.
        #expect(await source.readCount == 1)
    }

    @Test("crossing a threshold alerts for five seconds")
    func alert() async {
        let source = FakeClaudeUsageSource([.success(.limits(limit(0.85)))])
        let time = AdvancingTimeProvider(limit: 1)
        let task = start(source: source, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)

        #expect(await waitUntil { await dismiss.dismissedIDs == [ClaudeUsageActivityID.alert] })
        #expect(
            await present.presented.map(\.id) == [ClaudeUsageActivityID.session, ClaudeUsageActivityID.alert]
        )
        #expect(await present.presented.last?.priority == .high)
        #expect(await present.presented.map(\.alertStyle) == [nil, .compact])
        #expect(time.requestedSleeps.first == .seconds(5))
    }

    @Test("disabled does nothing")
    func disabled() async {
        let source = FakeClaudeUsageSource()
        let time = AdvancingTimeProvider()
        let repository = FakeClaudeUsagePreferencesRepository(isEnabled: false)
        let task = start(repository: repository, source: source, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await source.readCount == 0)
        #expect(await present.presented.isEmpty)
    }

    @Test("disabling stops and dismisses")
    func disabling() async {
        let repository = FakeClaudeUsagePreferencesRepository()
        let time = AdvancingTimeProvider()
        let task = start(repository: repository, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)
        #expect(await waitUntil { await present.presented.count == 1 })

        await repository.save(ClaudeUsagePreferences(isEnabled: false))
        #expect(await waitUntil { await dismiss.dismissedIDs == ClaudeUsageActivityID.all })
    }

    @Test("unpinned stays off the island and reads nothing on its own")
    func unpinned() async {
        let source = FakeClaudeUsageSource([.success(.limits(limit(0.85)))])
        let time = AdvancingTimeProvider()
        let task = start(repository: FakeClaudeUsagePreferencesRepository(isPinned: false), source: source, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await source.readCount == 0)
        #expect(await present.presented.isEmpty)
    }

    @Test("unpinning takes the standing usage away but leaves a card the user opened")
    func unpinning() async {
        let repository = FakeClaudeUsagePreferencesRepository()
        let time = AdvancingTimeProvider()
        let task = start(repository: repository, time: time)
        defer { task.cancel() }
        activity.continuation.yield(time.now)
        #expect(await waitUntil { await present.presented.count == 1 })

        await repository.save(ClaudeUsagePreferences(isEnabled: true, isPinned: false))
        let standing = [ClaudeUsageActivityID.session, ClaudeUsageActivityID.alert]
        #expect(await waitUntil { await dismiss.dismissedIDs == standing })
        try? await Task.sleep(for: .milliseconds(50))
        #expect(await dismiss.dismissedIDs == standing)
    }

    @Test("pinning while running puts the usage on the island")
    func pinningWhileRunning() async {
        let repository = FakeClaudeUsagePreferencesRepository(isPinned: false)
        let time = AdvancingTimeProvider()
        let task = start(repository: repository, time: time)
        defer { task.cancel() }
        try? await Task.sleep(for: .milliseconds(50))

        await repository.save(ClaudeUsagePreferences(isEnabled: true, isPinned: true))
        activity.continuation.yield(time.now)

        #expect(await waitUntil { await present.presented.map(\.id) == [ClaudeUsageActivityID.session] })
    }
}

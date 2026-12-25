import IKonaDomain
import Foundation
import IKonaApplication
import Testing
import IKonaApplicationTestSupport

@Suite("Claude Usage use cases")
struct ClaudeUsageUseCasesTests {
    private let limit = ClaudeUsageLimit(window: .session, used: 0.14, resetsAt: nil)
    private let time = AdvancingTimeProvider()
    private let store = ClaudeUsageStore()

    private func refresh(_ source: FakeClaudeUsageSource) -> DefaultRefreshClaudeUsageUseCase {
        DefaultRefreshClaudeUsageUseCase(
            store: store,
            claudeUsageSource: source,
            refreshPolicy: ClaudeUsageRefreshPolicy(),
            timeProvider: time
        )
    }

    private func snapshot() async throws -> ClaudeUsageSnapshot? {
        let result = try await DefaultObserveClaudeUsageUseCase(store: store).execute()
        var iterator = result.snapshots.makeAsyncIterator()
        return await iterator.next()
    }

    @Test("a reading is stored with its time")
    func refreshStores() async throws {
        try await refresh(FakeClaudeUsageSource([.success(.limits([limit]))])).execute(.init(trigger: .periodic))
        #expect(try await snapshot()?.usage == ClaudeUsage(limits: [limit], readAt: time.now))
    }

    @Test("a reading carries the plan")
    func refreshStoresPlan() async throws {
        let source = FakeClaudeUsageSource([.success(.limits([limit]))], plan: "pro")
        try await refresh(source).execute(.init(trigger: .periodic))
        #expect(try await snapshot()?.usage?.plan == "pro")
    }

    @Test("a reading that is not due is skipped")
    func refreshSkips() async throws {
        let source = FakeClaudeUsageSource([.success(.limits([limit]))])
        try await refresh(source).execute(.init(trigger: .periodic))
        time.advance(by: 29)
        try await refresh(source).execute(.init(trigger: .viewing))
        #expect(await source.readCount == 1)
    }

    @Test("cost-only and subscription reports replace each other without stale limits or plan")
    func billingSwitch() async throws {
        let source = FakeClaudeUsageSource([
            .success(.limits([limit])), .success(.costOnly), .failure(.timedOut), .success(.limits([limit])),
        ], plan: "pro")
        let useCase = refresh(source)
        try await useCase.execute(.init(trigger: .manual))
        try await useCase.execute(.init(trigger: .manual))
        let billing = try #require(try await snapshot())
        #expect(billing.usage?.report == .costOnly)
        #expect(billing.usage?.highest == nil && billing.usage?.plan == nil && billing.error == nil)
        try await useCase.execute(.init(trigger: .manual))
        let stale = try #require(try await snapshot())
        #expect(stale.usage?.isCostOnly == true && stale.error == .timedOut)
        try await useCase.execute(.init(trigger: .manual))
        let subscription = try #require(try await snapshot())
        #expect(subscription.usage?.limits == [limit] && subscription.usage?.plan == "pro")
        #expect(subscription.error == nil)
    }

    @Test("a failure keeps the last reading")
    func failureKeepsReading() async throws {
        let source = FakeClaudeUsageSource([.success(.limits([limit])), .failure(.timedOut)])
        try await refresh(source).execute(.init(trigger: .periodic))
        time.advance(by: 30)
        try await refresh(source).execute(.init(trigger: .viewing))
        let current = try await snapshot()
        #expect(current?.error == .timedOut)
        #expect(current?.usage?.limits == [limit])
        #expect(current?.isRefreshing == false)
    }

    @Test("showing presents the on-demand activity and reads")
    func show() async throws {
        let present = SpyPresentIslandActivityUseCase()
        let source = FakeClaudeUsageSource([.success(.limits([limit]))])
        try await DefaultShowClaudeUsageUseCase(
            presentIslandActivityUseCase: present,
            refreshClaudeUsageUseCase: refresh(source),
            timeProvider: time
        ).execute()
        #expect(await present.presented.map(\.id) == [ClaudeUsageActivityID.manual])
        #expect(await present.presented.first?.priority == .normal)
        #expect(await source.readCount == 1)
    }

    @Test("disabling saves and dismisses every activity")
    func disabling() async throws {
        let repository = FakeClaudeUsagePreferencesRepository()
        let dismiss = SpyDismissIslandActivityUseCase()
        try await DefaultUpdateClaudeUsagePreferencesUseCase(
            claudeUsagePreferencesRepository: repository,
            dismissIslandActivityUseCase: dismiss
        ).execute(.init(preferences: ClaudeUsagePreferences(isEnabled: false)))
        #expect(await repository.load().isEnabled == false)
        #expect(await dismiss.dismissedIDs == ClaudeUsageActivityID.all)
    }
}

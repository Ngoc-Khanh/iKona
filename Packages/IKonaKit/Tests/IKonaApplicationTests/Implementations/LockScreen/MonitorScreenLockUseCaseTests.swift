import IKonaApplication
import IKonaDomain
import Testing
import IKonaApplicationTestSupport

@Suite("MonitorScreenLockUseCase")
struct MonitorScreenLockUseCaseTests {
    private let source = FakeScreenLockSource()
    private let presenter = SpyIslandLockScreenPresenter()
    private let repository = FakeLockScreenPreferencesRepository()
    private let store = LockScreenStore()
    private let time = FakeLockScreenTimeProvider()
    private let sound = SpyScreenLockSoundPlayer()
    private let present = SpyPresentIslandActivityUseCase()
    private let dismiss = SpyDismissIslandActivityUseCase()

    @Test("locking raises the island above the lock screen and presents a critical lock activity")
    func lockPresents() async throws {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        let activity = try #require(await present.presented.first)
        #expect(activity.id == DefaultMonitorScreenLockUseCase.activityID)
        #expect(activity.kind == .lockScreen)
        #expect(activity.priority == .critical)
        #expect(await presenter.calls == [.show])
        #expect(await store.states().first() == .locked)
        await stop(task)
    }

    @Test("unlocking opens the lock, closes the indicator after the hold, then leaves the lock screen")
    func unlockHoldsThenDismisses() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        await source.send(.unlocked)
        await waitUntil { time.sleeps.count == 1 }
        #expect(time.sleeps == [DefaultMonitorScreenLockUseCase.unlockHold])
        #expect(await store.states().first() == .unlocked)
        #expect(await dismiss.dismissedIDs.isEmpty)
        time.finishSleep()
        await waitUntil { time.sleeps.count == 2 }
        #expect(time.sleeps.last == DefaultMonitorScreenLockUseCase.leaveDuration)
        #expect(await store.states().first() == .hidden)
        #expect(await presenter.calls == [.show])
        #expect(await dismiss.dismissedIDs.isEmpty)
        time.finishSleep()
        await waitUntil { await dismiss.dismissedIDs.count == 1 }
        #expect(await dismiss.dismissedIDs == [DefaultMonitorScreenLockUseCase.activityID])
        #expect(await presenter.calls == [.show, .remove])
        await stop(task)
    }

    @Test("locking again during the hold keeps the lock shown and closes it")
    func relockDuringHold() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        await source.send(.unlocked)
        await waitUntil { time.sleeps.count == 1 }
        await source.send(.locked)
        await waitUntil { await store.states().first() == .locked }
        time.finishSleep()
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await dismiss.dismissedIDs.isEmpty)
        #expect(await present.presented.count == 1)
        #expect(await presenter.calls == [.show])
        await stop(task)
    }

    @Test("a disabled feature ignores locking")
    func disabled() async {
        await repository.save(LockScreenPreferences(isEnabled: false))
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await present.presented.isEmpty)
        #expect(await presenter.calls.isEmpty)
        await stop(task)
    }

    @Test("without a way above the lock screen nothing is presented")
    func presenterUnavailable() async {
        let presenter = SpyIslandLockScreenPresenter(isAvailable: false)
        let task = start(presenter: presenter)
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await presenter.calls.count == 1 }
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await present.presented.isEmpty)
        #expect(await store.states().first() == .hidden)
        #expect(await sound.sounds.isEmpty)
        await source.send(.unlocked)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(time.sleeps.isEmpty)
        await stop(task)
    }

    @Test("starting while locked shows the lock at once")
    func startsLocked() async {
        let source = FakeScreenLockSource(initial: .locked)
        let task = start(source: source)
        await waitUntil { await present.presented.count == 1 }
        #expect(await presenter.calls == [.show])
        await stop(task)
    }

    @Test("disabling while locked hides the lock, and enabling again shows it")
    func toggleWhileLocked() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        await repository.save(LockScreenPreferences(isEnabled: false))
        await waitUntil { time.sleeps.count == 1 }
        #expect(await store.states().first() == .hidden)
        time.finishSleep()
        await waitUntil { await dismiss.dismissedIDs.count == 1 }
        #expect(await presenter.calls == [.show, .remove])
        await repository.save(LockScreenPreferences(isEnabled: true))
        await waitUntil { await present.presented.count == 2 }
        #expect(await presenter.calls == [.show, .remove, .show])
        await stop(task)
    }

    @Test("cancellation dismisses a shown lock and leaves the lock screen")
    func cancellation() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        await stop(task)
        #expect(await dismiss.dismissedIDs == [DefaultMonitorScreenLockUseCase.activityID])
        #expect(await presenter.calls == [.show, .remove])
    }

    @Test("locking again while the indicator closes brings it back without presenting twice")
    func relockWhileLeaving() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        await source.send(.unlocked)
        await waitUntil { time.sleeps.count == 1 }
        time.finishSleep()
        await waitUntil { time.sleeps.count == 2 }
        await source.send(.locked)
        await waitUntil { await store.states().first() == .locked }
        time.finishSleep()
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await store.states().first() == .locked)
        #expect(await present.presented.count == 1)
        #expect(await dismiss.dismissedIDs.isEmpty)
        #expect(await presenter.calls == [.show])
        await stop(task)
    }

    @Test("unlocking while a disabled indicator closes neither shows it again nor makes a sound")
    func unlockWhileLeaving() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await waitUntil { await present.presented.count == 1 }
        await repository.save(LockScreenPreferences(isEnabled: false))
        await waitUntil { time.sleeps.count == 1 }
        await source.send(.unlocked)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await store.states().first() == .hidden)
        time.finishSleep()
        await waitUntil { await dismiss.dismissedIDs.count == 1 }
        #expect(time.sleeps.count == 1)
        #expect(await sound.sounds == [.locked])
        await stop(task)
    }

    @Test("locking and unlocking each play their sound once")
    func playsSounds() async {
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await source.send(.locked)
        await source.send(.unlocked)
        await source.send(.unlocked)
        await waitUntil { time.sleeps.count == 1 }
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await sound.sounds == [.locked, .unlocked])
        #expect(time.sleeps.count == 1)
        await stop(task)
    }

    @Test("with sounds off the lock is shown silently")
    func soundsOff() async {
        await repository.save(LockScreenPreferences(isEnabled: true, playsSounds: false))
        let task = start()
        await waitUntil { await source.subscriptions == 1 }
        await source.send(.locked)
        await source.send(.unlocked)
        await waitUntil { time.sleeps.count == 1 }
        #expect(await present.presented.count == 1)
        #expect(await sound.sounds.isEmpty)
        await stop(task)
    }

    @Test("a lock that was already there makes no sound")
    func silentWhenAlreadyLocked() async {
        let task = start(source: FakeScreenLockSource(initial: .locked))
        await waitUntil { await present.presented.count == 1 }
        await repository.save(LockScreenPreferences(isEnabled: false))
        await waitUntil { time.sleeps.count == 1 }
        await repository.save(LockScreenPreferences(isEnabled: true))
        await waitUntil { await store.states().first() == .locked }
        #expect(await sound.sounds.isEmpty)
        await stop(task)
    }

    private func start(
        source: FakeScreenLockSource? = nil,
        presenter: SpyIslandLockScreenPresenter? = nil
    ) -> Task<Void, any Error> {
        let useCase = DefaultMonitorScreenLockUseCase(
            screenLockSource: source ?? self.source,
            lockScreenPresenter: presenter ?? self.presenter,
            preferencesRepository: repository,
            store: store,
            soundPlayer: sound,
            timeProvider: time,
            presentIslandActivityUseCase: present,
            dismissIslandActivityUseCase: dismiss
        )
        return Task { try await useCase.execute() }
    }

    private func stop(_ task: Task<Void, any Error>) async {
        task.cancel()
        _ = try? await task.value
    }
}

private func waitUntil(_ condition: @escaping () async -> Bool) async {
    for _ in 0..<1_000 {
        if await condition() { return }
        try? await Task.sleep(for: .milliseconds(1))
    }
}

private extension AsyncStream {
    func first() async -> Element? {
        var iterator = makeAsyncIterator()
        return await iterator.next()
    }
}

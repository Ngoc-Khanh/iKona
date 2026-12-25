import Foundation
import IKonaApplication
import IKonaDomain
import Testing
import IKonaApplicationTestSupport

@Suite("MonitorBatteryUseCase")
struct MonitorBatteryUseCaseTests {
    @Test("plugging in after the baseline presents the charging notice and expires it", .timeLimit(.minutes(1)))
    func chargingNoticeExpires() async throws {
        let time = AdvancingTimeProvider(limit: 1)
        let harness = BatteryMonitorHarness(timeProvider: time)
        let task = await harness.start()
        await harness.source.publish(status(50))
        await harness.source.publish(status(50, adapter: true))

        #expect(await waitUntil { await !harness.dismiss.commands.isEmpty })
        let presented = await harness.present.presented
        #expect(presented.map(\.id) == ["battery.notification.1"])
        #expect(presented.first?.kind == .battery)
        #expect(presented.first?.priority == .high)
        #expect(presented.first?.alertStyle == .expanded)
        #expect(await harness.store.currentSnapshot?.kind == .charging)
        #expect(await harness.dismiss.commands.first == DismissIslandActivityCommand(
            activityID: "battery.notification.1", waitsForPointerExit: true
        ))
        #expect(time.requestedSleeps.first == .seconds(2))

        task.cancel()
        _ = try? await task.value
    }

    @Test("the baseline never shows a notice", .timeLimit(.minutes(1)))
    func baselineIsSilent() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(10, lowPower: true))
        await harness.source.publish(status(9, lowPower: true))
        await harness.source.publish(status(9, adapter: true, lowPower: true))

        #expect(await waitUntil { await harness.present.presented.count == 1 })
        #expect(await harness.store.currentSnapshot?.kind == .charging)
        await harness.source.finish()
        try await task.value
        #expect(await harness.present.presented.count == 1)
        #expect(await harness.sound.playCount == 0)
    }

    @Test("low battery warns once per crossing and plays the sound each time", .timeLimit(.minutes(1)))
    func lowBatteryOncePerCrossing() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        for percent in [25, 20, 19, 25, 20] {
            await harness.source.publish(status(percent))
        }
        await harness.source.finish()
        try await task.value

        #expect(await harness.present.presented.map(\.id) == ["battery.notification.1", "battery.notification.2"])
        #expect(await harness.sound.playCount == 2)
    }

    @Test("the low battery sound follows its setting", .timeLimit(.minutes(1)))
    func soundSetting() async throws {
        var preferences = BatteryPreferences.default
        preferences.playsSoundOnLowBattery = false
        let harness = BatteryMonitorHarness(preferences: preferences)
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(20))
        await harness.source.finish()
        try await task.value

        #expect(await harness.present.presented.count == 1)
        #expect(await harness.sound.playCount == 0)
    }

    @Test("a low battery card stays at least six seconds", .timeLimit(.minutes(1)))
    func lowBatteryHold() async throws {
        let time = AdvancingTimeProvider(limit: 1)
        let harness = BatteryMonitorHarness(timeProvider: time)
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(20))
        #expect(await waitUntil { await !harness.dismiss.commands.isEmpty })
        #expect(time.requestedSleeps.first == .seconds(6))
        task.cancel()
        _ = try? await task.value
    }

    @Test("a newer notice replaces the one on screen", .timeLimit(.minutes(1)))
    func replacement() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(50))
        await harness.source.publish(status(50, adapter: true))
        await harness.source.publish(status(50, adapter: true, lowPower: true))

        #expect(await waitUntil { await harness.present.presented.count == 2 })
        #expect(await waitUntil { await !harness.dismiss.commands.isEmpty })
        #expect(await harness.dismiss.commands.first == DismissIslandActivityCommand(activityID: "battery.notification.1"))
        let current = await harness.store.currentSnapshot
        #expect(current?.kind == .lowPowerMode)
        #expect(current?.generation == 2)

        task.cancel()
        _ = try? await task.value
    }

    @Test("a status change updates the notice on screen without presenting again", .timeLimit(.minutes(1)))
    func statusUpdatesSnapshot() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(50))
        await harness.source.publish(status(50, adapter: true))
        #expect(await waitUntil { await harness.present.presented.count == 1 })
        await harness.island.show("battery.notification.1")
        var estimated = status(50, adapter: true)
        estimated.timeRemaining = .seconds(1_800)
        await harness.source.publish(estimated)

        #expect(await waitUntil { await harness.store.currentSnapshot?.status == estimated })
        #expect(await harness.present.presented.count == 1)

        task.cancel()
        _ = try? await task.value
    }

    @Test("turning the feature off removes the notice and silences later changes", .timeLimit(.minutes(1)))
    func disablingRemovesNotice() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(50))
        await harness.source.publish(status(50, adapter: true))
        #expect(await waitUntil { await harness.present.presented.count == 1 })

        var disabled = BatteryPreferences.default
        disabled.isEnabled = false
        await harness.repository.save(disabled)
        #expect(await waitUntil { await !harness.dismiss.dismissedIDs.isEmpty })
        #expect(await harness.store.currentSnapshot == nil)
        #expect(await harness.dismiss.dismissedIDs == ["battery.notification.1"])

        await harness.source.publish(status(50))
        await harness.source.publish(status(50, adapter: true))
        await harness.source.finish()
        try await task.value
        #expect(await harness.present.presented.count == 1)
    }

    @Test("cancellation clears and dismisses the notice", .timeLimit(.minutes(1)))
    func cancellationCleansUp() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(50))
        await harness.source.publish(status(50, adapter: true))
        #expect(await waitUntil { await harness.present.presented.count == 1 })

        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await harness.store.currentSnapshot == nil)
        #expect(await harness.dismiss.dismissedIDs == ["battery.notification.1"])
    }
}

private func status(_ percent: Int, adapter: Bool = false, lowPower: Bool = false) -> BatteryStatus {
    BatteryStatus(
        level: Double(percent) / 100,
        isOnPowerAdapter: adapter,
        isCharging: adapter,
        isLowPowerModeEnabled: lowPower
    )
}

struct BatteryMonitorHarness {
    let source = FakePowerSourceMonitor()
    let sound = SpyBatteryAlertSoundPlayer()
    let repository: FakeBatteryPreferencesRepository
    let store = BatteryNotificationStore()
    let present = SpyPresentIslandActivityUseCase()
    let dismiss = SpyDismissIslandActivityUseCase()
    let island = StubIslandDisplay()
    let useCase: DefaultMonitorBatteryUseCase

    init(preferences: BatteryPreferences = .default, timeProvider: any TimeProvider = StubBlockingTimeProvider()) {
        repository = FakeBatteryPreferencesRepository(preferences)
        useCase = DefaultMonitorBatteryUseCase(
            powerSourceMonitor: source,
            alertSoundPlayer: sound,
            preferencesRepository: repository,
            store: store,
            timeProvider: timeProvider,
            presentIslandActivityUseCase: present,
            dismissIslandActivityUseCase: dismiss,
            observeIslandStateUseCase: island
        )
    }

    func start() async -> Task<Void, any Error> {
        let useCase = useCase
        let task = Task { try await useCase.execute() }
        await source.waitForSubscription()
        return task
    }
}

/// What the island shows, set by the test.
actor StubIslandDisplay: ObserveIslandStateUseCase {
    private var displayed: IslandActivity?

    func show(_ id: IslandActivity.ID?) {
        displayed = id.map {
            IslandActivity(id: $0, kind: .battery, priority: .high, startedAt: Date(timeIntervalSinceReferenceDate: 0))
        }
    }

    func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        let snapshot = IslandSnapshot(mode: .expanded, displayedActivity: displayed)
        return ObserveIslandStateResult(snapshots: AsyncStream { $0.yield(snapshot) })
    }
}

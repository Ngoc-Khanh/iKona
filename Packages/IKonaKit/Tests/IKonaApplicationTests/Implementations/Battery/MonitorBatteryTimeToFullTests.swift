import Foundation
import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

/// macOS has no time to full for a minute or two after the charger goes in; it gets its own notice then.
@Suite("MonitorBatteryUseCase time to full")
struct MonitorBatteryTimeToFullTests {
    @Test("an estimate after the card has gone brings one compact notice", .timeLimit(.minutes(1)))
    func compactNoticeOnce() async throws {
        let harness = BatteryMonitorHarness(timeProvider: AdvancingTimeProvider(limit: 1))
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(25, adapter: true))
        #expect(await waitUntil { await !harness.dismiss.commands.isEmpty })

        await harness.source.publish(estimated(26))
        await harness.source.publish(estimated(27))

        #expect(await waitUntil { await harness.store.currentSnapshot?.status == estimated(27) })
        let presented = await harness.present.presented
        #expect(presented.map(\.id) == ["battery.notification.1", "battery.notification.2"])
        #expect(presented.last?.alertStyle == .compact)
        #expect(presented.last?.priority == .high)
        #expect(await harness.store.currentSnapshot?.kind == .timeToFull)

        task.cancel()
        _ = try? await task.value
    }

    @Test("an estimate while the card is up only updates the card", .timeLimit(.minutes(1)))
    func cardTakesEstimate() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(25, adapter: true))
        #expect(await waitUntil { await harness.present.presented.count == 1 })
        await harness.island.show("battery.notification.1")
        await harness.source.publish(estimated(26))

        #expect(await waitUntil { await harness.store.currentSnapshot?.status == estimated(26) })
        #expect(await harness.present.presented.count == 1)
        #expect(await harness.store.currentSnapshot?.kind == .charging)

        task.cancel()
        _ = try? await task.value
    }

    @Test("a card the pointer holds past its timer takes the estimate", .timeLimit(.minutes(1)))
    func heldCardTakesEstimate() async throws {
        let harness = BatteryMonitorHarness(timeProvider: AdvancingTimeProvider(limit: 1))
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(25, adapter: true))
        #expect(await waitUntil { await !harness.dismiss.commands.isEmpty })
        await harness.island.show("battery.notification.1")

        await harness.source.publish(estimated(26))

        #expect(await waitUntil { await harness.store.currentSnapshot?.status == estimated(26) })
        #expect(await harness.present.presented.count == 1)

        task.cancel()
        _ = try? await task.value
    }

    @Test("a card closed before its timer ran out leaves the estimate its own notice", .timeLimit(.minutes(1)))
    func closedCardBringsNotice() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(25, adapter: true))
        await harness.source.publish(estimated(26))

        #expect(await waitUntil { await harness.present.presented.count == 2 })
        #expect(await harness.store.currentSnapshot?.kind == .timeToFull)

        task.cancel()
        _ = try? await task.value
    }

    @Test("another card on screen keeps the estimate for later", .timeLimit(.minutes(1)))
    func anotherCardKeepsEstimate() async throws {
        let harness = BatteryMonitorHarness()
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(25, adapter: true))
        var lowPower = status(25, adapter: true)
        lowPower.isLowPowerModeEnabled = true
        await harness.source.publish(lowPower)
        #expect(await waitUntil { await harness.present.presented.count == 2 })
        await harness.island.show("battery.notification.2")
        var estimate = estimated(26)
        estimate.isLowPowerModeEnabled = true
        await harness.source.publish(estimate)
        #expect(await waitUntil { await harness.store.currentSnapshot?.status == estimate })
        #expect(await harness.present.presented.count == 2)

        await harness.island.show(nil)
        await harness.source.publish(estimate)

        #expect(await waitUntil { await harness.present.presented.count == 3 })
        #expect(await harness.store.currentSnapshot?.kind == .timeToFull)

        task.cancel()
        _ = try? await task.value
    }

    @Test("unplugging closes the compact notice", .timeLimit(.minutes(1)))
    func unplugCloses() async throws {
        let harness = BatteryMonitorHarness(timeProvider: AdvancingTimeProvider(limit: 1))
        let task = await harness.start()
        await harness.source.publish(status(25))
        await harness.source.publish(status(25, adapter: true))
        #expect(await waitUntil { await !harness.dismiss.commands.isEmpty })
        await harness.source.publish(estimated(26))
        #expect(await waitUntil { await harness.present.presented.count == 2 })

        await harness.source.publish(status(26))

        #expect(await waitUntil { await harness.store.currentSnapshot == nil })
        #expect(await harness.dismiss.dismissedIDs.last == "battery.notification.2")

        task.cancel()
        _ = try? await task.value
    }
}

private func status(_ percent: Int, adapter: Bool = false) -> BatteryStatus {
    BatteryStatus(level: Double(percent) / 100, isOnPowerAdapter: adapter, isCharging: adapter)
}

private func estimated(_ percent: Int) -> BatteryStatus {
    BatteryStatus(level: Double(percent) / 100, isOnPowerAdapter: true, isCharging: true,
                  timeRemaining: .seconds(9_540))
}

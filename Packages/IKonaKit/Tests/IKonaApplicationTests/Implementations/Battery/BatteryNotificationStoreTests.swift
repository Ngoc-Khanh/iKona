@testable import IKonaApplication
import IKonaDomain
import Testing

@Suite("BatteryNotificationStore")
struct BatteryNotificationStoreTests {
    private let charging = BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true)

    @Test("begin numbers each notice and publishes it after the current value", .timeLimit(.minutes(1)))
    func beginPublishes() async {
        let store = BatteryNotificationStore()
        let result = try? await DefaultObserveBatteryNotificationUseCase(store: store).execute()
        var iterator = result?.snapshots.makeAsyncIterator()
        #expect(await iterator?.next() == .some(nil))
        let first = await store.begin(kind: .charging, status: charging)
        #expect(first.activityID == "battery.notification.1")
        #expect(first.generation == 1)
        #expect(await iterator?.next() == .some(first))
        let second = await store.begin(kind: .lowPowerMode, status: charging)
        #expect(second.activityID == "battery.notification.2")
        #expect(await store.currentSnapshot == second)
    }

    @Test("update and clear publish changed snapshots only", .timeLimit(.minutes(1)))
    func updateAndClearPublish() async throws {
        let store = BatteryNotificationStore()
        let result = try await DefaultObserveBatteryNotificationUseCase(store: store).execute()
        var iterator = result.snapshots.makeAsyncIterator()
        #expect(await iterator.next() == .some(nil))

        let first = await store.begin(kind: .charging, status: charging)
        #expect(await iterator.next() == .some(.some(first)))

        var updated = charging
        updated.timeRemaining = .seconds(1_800)
        await store.update(updated, generation: first.generation)
        let updatedSnapshot = await iterator.next()
        let expectedUpdatedSnapshot = BatteryNotificationSnapshot(
            activityID: first.activityID,
            generation: first.generation,
            kind: first.kind,
            status: updated
        )
        #expect(updatedSnapshot == .some(.some(expectedUpdatedSnapshot)))

        await store.update(updated, generation: first.generation)
        #expect(await store.clear(generation: first.generation) == expectedUpdatedSnapshot)
        #expect(await iterator.next() == .some(nil))
    }

    @Test("update and clear ignore an older generation")
    func generationGuard() async {
        let store = BatteryNotificationStore()
        let first = await store.begin(kind: .charging, status: charging)
        let second = await store.begin(kind: .lowPowerMode, status: charging)
        var later = charging
        later.timeRemaining = .seconds(1_800)
        await store.update(later, generation: first.generation)
        #expect(await store.currentSnapshot?.status == charging)
        #expect(await store.clear(generation: first.generation) == nil)
        await store.update(later, generation: second.generation)
        #expect(await store.currentSnapshot?.status == later)
        #expect(await store.clear(generation: second.generation)?.kind == .lowPowerMode)
        #expect(await store.currentSnapshot == nil)
    }
}

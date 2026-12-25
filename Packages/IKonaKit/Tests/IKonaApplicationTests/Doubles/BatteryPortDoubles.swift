import Foundation
import IKonaDomain

actor FakePowerSourceMonitor: PowerSourceMonitor {
    private let stream = AsyncStream<BatteryStatus>.makeStream()
    private var subscribed = false
    private var subscriptionWaiters: [CheckedContinuation<Void, Never>] = []

    func statusChanges() -> AsyncStream<BatteryStatus> {
        subscribed = true
        subscriptionWaiters.forEach { $0.resume() }
        subscriptionWaiters.removeAll()
        return stream.stream
    }

    func publish(_ status: BatteryStatus) { stream.continuation.yield(status) }
    func finish() { stream.continuation.finish() }

    func waitForSubscription() async {
        if subscribed { return }
        await withCheckedContinuation { subscriptionWaiters.append($0) }
    }
}

actor SpyBatteryAlertSoundPlayer: BatteryAlertSoundPlayer {
    private(set) var playCount = 0
    func playLowBatteryAlert() { playCount += 1 }
}

actor SpyBatterySettingsOpener: BatterySettingsOpener {
    private(set) var openCount = 0
    func open() async throws { openCount += 1 }
}

actor FakeBatteryPreferencesRepository: BatteryPreferencesRepository {
    private var value: BatteryPreferences
    private var continuations: [AsyncStream<BatteryPreferences>.Continuation] = []

    init(_ value: BatteryPreferences = .default) { self.value = value }

    func load() -> BatteryPreferences { value }

    func save(_ value: BatteryPreferences) {
        self.value = value
        continuations.forEach { $0.yield(value) }
    }

    func changes() -> AsyncStream<BatteryPreferences> {
        let (stream, continuation) = AsyncStream.makeStream(of: BatteryPreferences.self)
        continuations.append(continuation)
        continuation.yield(value)
        return stream
    }
}

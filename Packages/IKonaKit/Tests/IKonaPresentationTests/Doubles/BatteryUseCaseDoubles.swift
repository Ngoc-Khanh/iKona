import IKonaApplication
import IKonaDomain

final class StubObserveBatteryNotificationUseCase: ObserveBatteryNotificationUseCase {
    private let stream: AsyncStream<BatteryNotificationSnapshot?>
    private let continuation: AsyncStream<BatteryNotificationSnapshot?>.Continuation

    init() { (stream, continuation) = AsyncStream.makeStream(of: BatteryNotificationSnapshot?.self) }

    func execute(_ command: Void) async throws -> ObserveBatteryNotificationResult {
        ObserveBatteryNotificationResult(snapshots: stream)
    }

    func send(_ value: BatteryNotificationSnapshot?) { continuation.yield(value) }
}

final class StubObserveBatteryPreferencesUseCase: ObserveBatteryPreferencesUseCase {
    private let stream: AsyncStream<BatteryPreferences>
    private let continuation: AsyncStream<BatteryPreferences>.Continuation

    init() { (stream, continuation) = AsyncStream.makeStream(of: BatteryPreferences.self) }

    func execute(_ command: Void) async throws -> ObserveBatteryPreferencesResult {
        ObserveBatteryPreferencesResult(preferences: stream)
    }

    func send(_ value: BatteryPreferences) { continuation.yield(value) }
}

struct BatteryUpdateFailure: Error {}

actor SpyUpdateBatteryPreferencesUseCase: UpdateBatteryPreferencesUseCase {
    private(set) var values: [BatteryPreferences] = []
    private var failsNext = false

    func failNext() { failsNext = true }

    func execute(_ command: UpdateBatteryPreferencesCommand) async throws {
        if failsNext {
            failsNext = false
            throw BatteryUpdateFailure()
        }
        values.append(command.preferences)
    }
}

actor SpyOpenBatterySettingsUseCase: OpenBatterySettingsUseCase {
    private(set) var callCount = 0
    func execute(_ command: Void) async throws { callCount += 1 }
}

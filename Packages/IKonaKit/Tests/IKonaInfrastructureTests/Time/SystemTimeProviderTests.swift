import Foundation
import IKonaDomain
import IKonaInfrastructure
import Testing

@Suite("SystemTimeProvider")
struct SystemTimeProviderTests {
    @Test("now is the current wall-clock time")
    func nowIsCurrentTime() {
        let timeProvider: any TimeProvider = SystemTimeProvider()

        let difference = abs(timeProvider.now.timeIntervalSinceNow)

        #expect(difference < 1)
    }

    @Test("sleep waits at least the requested duration")
    func sleepWaits() async throws {
        let timeProvider = SystemTimeProvider()
        let clock = ContinuousClock()

        let elapsed = try await clock.measure {
            try await timeProvider.sleep(for: .milliseconds(50))
        }

        #expect(elapsed >= .milliseconds(50))
    }

    @Test(
        "sleep tolerance is a tenth of the duration, capped so long sleeps still end on time",
        arguments: [
            (Duration.milliseconds(50), Duration.milliseconds(5)),
            (.seconds(1), .milliseconds(100)),
            (.seconds(120), .milliseconds(100)),
            (.seconds(3 * 3600), .milliseconds(100)),
            (.zero, .zero),
        ]
    )
    func sleepTolerance(duration: Duration, expected: Duration) {
        #expect(SystemTimeProvider.tolerance(for: duration) == expected)
    }

    @Test("sleep throws CancellationError when the task is cancelled")
    func sleepIsCancellable() async {
        let timeProvider = SystemTimeProvider()
        let task = Task { try await timeProvider.sleep(for: .seconds(10)) }

        task.cancel()

        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

import Foundation
import IKonaDomain
import Synchronization

/// A fixed `now`; `sleep` returns at once and records the requested duration.
final class StubTimeProvider: TimeProvider {
    let now: Date
    private let sleeps = Mutex<[Duration]>([])

    init(now: Date = Date(timeIntervalSinceReferenceDate: 0)) {
        self.now = now
    }

    var requestedSleeps: [Duration] {
        sleeps.withLock { $0 }
    }

    func sleep(for duration: Duration) async throws {
        sleeps.withLock { $0.append(duration) }
    }
}

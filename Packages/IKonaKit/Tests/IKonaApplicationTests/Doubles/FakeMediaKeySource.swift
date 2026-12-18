import Foundation
import IKonaDomain

/// Broadcasts presses and access changes to every subscriber; granting access answers a request.
actor FakeMediaKeySource: MediaKeySource {
    private var isGranted: Bool
    private var pressContinuations: [UUID: AsyncStream<MediaKey>.Continuation] = [:]
    private var accessContinuations: [UUID: AsyncStream<Bool>.Continuation] = [:]
    private(set) var requestCount = 0

    init(isGranted: Bool = false) {
        self.isGranted = isGranted
    }

    func mediaKeyPresses() -> AsyncStream<MediaKey> {
        let (stream, continuation) = AsyncStream<MediaKey>.makeStream()
        pressContinuations[UUID()] = continuation
        return stream
    }

    func accessChanges() -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream<Bool>.makeStream()
        accessContinuations[UUID()] = continuation
        continuation.yield(isGranted)
        return stream
    }

    func requestAccess() {
        requestCount += 1
        isGranted = true
        for continuation in accessContinuations.values { continuation.yield(true) }
    }

    func press(_ key: MediaKey) {
        for continuation in pressContinuations.values { continuation.yield(key) }
    }
}

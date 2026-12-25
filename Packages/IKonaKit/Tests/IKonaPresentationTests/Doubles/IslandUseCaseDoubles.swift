import IKonaApplication
import IKonaDomain

/// Serves one stream of layouts the test feeds with `send(_:)`.
final class StubObserveIslandLayoutUseCase: ObserveIslandLayoutUseCase {
    private let stream: AsyncStream<IslandLayout>
    private let continuation: AsyncStream<IslandLayout>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: IslandLayout.self)
    }

    func execute(_ command: Void) async throws -> ObserveIslandLayoutResult {
        ObserveIslandLayoutResult(layouts: stream)
    }

    func send(_ layout: IslandLayout) {
        continuation.yield(layout)
    }
}

/// Serves one stream of hover changes the test feeds with `send(_:)`.
final class StubObserveIslandHoverUseCase: ObserveIslandHoverUseCase {
    private let stream: AsyncStream<IslandHoverRegion?>
    private let continuation: AsyncStream<IslandHoverRegion?>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: IslandHoverRegion?.self)
    }

    func execute(_ command: Void) async throws -> ObserveIslandHoverResult {
        ObserveIslandHoverResult(regions: stream)
    }

    func send(_ region: IslandHoverRegion?) {
        continuation.yield(region)
    }
}

actor SpyDismissIslandActivityUseCase: DismissIslandActivityUseCase {
    private(set) var dismissedIDs: [IslandActivity.ID] = []

    func execute(_ command: DismissIslandActivityCommand) async throws {
        dismissedIDs.append(command.activityID)
    }
}

actor SpyDismissIslandAlertsUseCase: DismissIslandAlertsUseCase {
    private(set) var callCount = 0
    func execute(_ command: Void) async throws { callCount += 1 }
}

actor SpyExpandIslandUseCase: ExpandIslandUseCase {
    private(set) var triggers: [IslandExpansionTrigger] = []

    func execute(_ command: ExpandIslandCommand) async throws {
        triggers.append(command.trigger)
    }
}

actor SpyShowDemoIslandActivityUseCase: ShowDemoIslandActivityUseCase {
    private(set) var callCount = 0

    func execute(_ command: Void) async throws {
        callCount += 1
    }
}

private enum StubFailure: Error {
    case unavailable
}

actor StubThrowingObserveIslandStateUseCase: ObserveIslandStateUseCase {
    private(set) var called = false

    func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        called = true
        throw StubFailure.unavailable
    }
}

actor StubThrowingDismissIslandActivityUseCase: DismissIslandActivityUseCase {
    private(set) var called = false

    func execute(_ command: DismissIslandActivityCommand) async throws {
        called = true
        throw StubFailure.unavailable
    }
}

actor StubThrowingShowDemoIslandActivityUseCase: ShowDemoIslandActivityUseCase {
    private(set) var called = false

    func execute(_ command: Void) async throws {
        called = true
        throw StubFailure.unavailable
    }
}

import IKonaApplication
import IKonaDomain

actor SpyExpandIslandUseCase: ExpandIslandUseCase {
    private(set) var triggers: [IslandExpansionTrigger] = []
    var callCount: Int { triggers.count }

    func execute(_ command: ExpandIslandCommand) async throws {
        triggers.append(command.trigger)
    }
}

actor SpyCollapseIslandUseCase: CollapseIslandUseCase {
    let calls = AsyncStream.makeStream(of: Void.self)
    private(set) var callCount = 0

    func execute(_ command: Void) async throws {
        callCount += 1
        calls.continuation.yield()
    }
}

actor SpyIslandModeLog {
    private(set) var events: [String] = []

    func record(_ event: String) {
        events.append(event)
    }
}

struct SpyGatedExpandIslandUseCase: ExpandIslandUseCase {
    let log: SpyIslandModeLog
    let started = AsyncStream.makeStream(of: Void.self)
    let cancelled = AsyncStream.makeStream(of: Void.self)
    let gate = AsyncStream.makeStream(of: Void.self)

    func execute(_ command: ExpandIslandCommand) async throws {
        // An in-flight adapter operation need not stop as soon as its caller is cancelled.
        let operation = Task {
            var iterator = gate.stream.makeAsyncIterator()
            _ = await iterator.next()
            await log.record("expand")
        }
        await withTaskCancellationHandler {
            started.continuation.yield()
            await operation.value
        } onCancel: {
            cancelled.continuation.yield()
        }
    }
}

struct SpyLoggingCollapseIslandUseCase: CollapseIslandUseCase {
    let log: SpyIslandModeLog

    func execute(_ command: Void) async throws {
        await log.record("collapse")
    }
}

struct StubError: Error {}

struct StubFailingExpandIslandUseCase: ExpandIslandUseCase {
    func execute(_ command: ExpandIslandCommand) async throws {
        throw StubError()
    }
}

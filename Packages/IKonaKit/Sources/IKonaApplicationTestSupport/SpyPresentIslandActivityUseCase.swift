import IKonaApplication
import IKonaDomain

public actor SpyPresentIslandActivityUseCase: PresentIslandActivityUseCase {
    public init() {}

    public private(set) var presented: [IslandActivity] = []

    private var nextError: (any Error)?

    private var nextPause: (@Sendable () async -> Void)?

    public func pauseNext() -> (started: AsyncStream<Void>, resume: AsyncStream<Void>.Continuation) {
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        nextPause = {
            started.continuation.yield()
            var iterator = resume.stream.makeAsyncIterator()
            _ = await iterator.next()
        }
        return (started.stream, resume.continuation)
    }

    public func failNext(with error: any Error) {
        nextError = error
    }

    public func execute(_ command: PresentIslandActivityCommand) async throws {
        let error = nextError
        nextError = nil
        let pause = nextPause
        nextPause = nil
        await pause?()
        if let nextError = error {
            throw nextError
        }
        presented.append(command.activity)
    }
}

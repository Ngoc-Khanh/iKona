@testable import IKonaInfrastructure
import Testing

@Suite("SharedStreams")
struct SharedStreamsTests {
    /// Sources the test feeds, one per start.
    private actor Sources {
        private(set) var continuations: [AsyncStream<Int>.Continuation] = []
        private(set) var stopped = 0

        func add(_ continuation: AsyncStream<Int>.Continuation) { continuations.append(continuation) }
        func stop() { stopped += 1 }
    }

    private let sources = Sources()
    private let shared: SharedStreams<String, Int>

    init() {
        shared = SharedStreams { [sources] _ in
            let (stream, continuation) = AsyncStream.makeStream(of: Int.self)
            continuation.onTermination = { _ in Task { await sources.stop() } }
            Task { await sources.add(continuation) }
            return stream
        }
    }

    private func eventually(_ condition: () async -> Bool) async -> Bool {
        for _ in 0..<200 {
            if await condition() { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return false
    }

    @Test("readers of one key share a source, which stops after the last one")
    func shares() async throws {
        let first = await shared.stream(for: "music")
        let second = await shared.stream(for: "music")
        try #require(await eventually { await sources.continuations.count == 1 })
        await sources.continuations[0].yield(7)
        for stream in [first, second] {
            var elements = stream.makeAsyncIterator()
            #expect(await elements.next() == 7)
        }

        let reading = Task { for await _ in first {} }
        reading.cancel()
        await reading.value
        #expect(await sources.stopped == 0)
        let lastReading = Task { for await _ in second {} }
        lastReading.cancel()
        await lastReading.value
        #expect(await eventually { await sources.stopped == 1 })
    }

    @Test("a source that ends finishes its readers and starts again for the next one")
    func restarts() async throws {
        let first = await shared.stream(for: "music")
        try #require(await eventually { await sources.continuations.count == 1 })
        await sources.continuations[0].finish()
        var elements = first.makeAsyncIterator()
        #expect(await elements.next() == nil)

        let second = await shared.stream(for: "music")
        #expect(await eventually { await sources.continuations.count == 2 })
        _ = second
    }
}

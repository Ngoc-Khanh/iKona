import IKonaApplication
import IKonaDomain
import Testing

@Suite("Audio level use cases")
struct AudioLevelUseCasesTests {
    private let source = FakeAudioLevelSource()
    private let time = ManualTimeProvider()

    private static let loud = AudioLevels(bands: [1, 0.8, 0.6, 0.4, 0.2])
    private static let soft = AudioLevels(bands: [0.1, 0.1, 0.1, 0.1, 0.1])

    private func observe() async throws -> AsyncStream<AudioLevels?>.AsyncIterator {
        let useCase = DefaultObserveAudioLevelsUseCase(audioLevelSource: source, timeProvider: time)
        let command = ObserveAudioLevelsCommand(bundleID: "com.example.player")
        return try await useCase.execute(command).levels.makeAsyncIterator()
    }

    @Test("taps the named app")
    func tapsTheApp() async throws {
        _ = try await observe()
        #expect(source.bundleIDs == ["com.example.player"])
    }

    @Test("says nothing until a signal arrives, then passes the levels on")
    func waitsForSignal() async throws {
        var levels = try await observe()
        source.send(nil)
        source.send(nil)
        source.send(Self.loud)
        source.send(Self.soft)
        #expect(await levels.next() == .some(Self.loud))
        #expect(await levels.next() == .some(Self.soft))
    }

    @Test("short silence is flat bars; 5 s of it goes back to the loop once, until the signal returns")
    func silence() async throws {
        var levels = try await observe()
        source.send(Self.loud)
        #expect(await levels.next() == .some(Self.loud))
        source.send(nil)
        #expect(await levels.next() == .some(.silent))
        time.advance(by: 4.9)
        source.send(nil)
        #expect(await levels.next() == .some(.silent))
        time.advance(by: 0.1)
        source.send(nil)
        source.send(nil)
        source.send(Self.soft)
        #expect(await levels.next() == .some(nil))
        #expect(await levels.next() == .some(Self.soft))
    }

    @Test("a signal between silences restarts the 5 s")
    func silenceRestarts() async throws {
        var levels = try await observe()
        source.send(Self.loud)
        _ = await levels.next()
        source.send(nil)
        _ = await levels.next()
        time.advance(by: 4)
        source.send(Self.loud)
        _ = await levels.next()
        time.advance(by: 4)
        source.send(nil)
        #expect(await levels.next() == .some(.silent))
    }

    @Test("ends with the source")
    func ends() async throws {
        var levels = try await observe()
        source.finish()
        #expect(await levels.next() == nil)
    }

    @Test("a consumer that stops listening stops the capture")
    func cancellation() async throws {
        let useCase = DefaultObserveAudioLevelsUseCase(audioLevelSource: source, timeProvider: time)
        let stream = try await useCase.execute(ObserveAudioLevelsCommand(bundleID: "com.example.player")).levels
        let consumer = Task { for await _ in stream {} }
        consumer.cancel()
        await consumer.value
        for _ in 0..<200 where !source.isTerminated {
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(source.isTerminated)
    }
}

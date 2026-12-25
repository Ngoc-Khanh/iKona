import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Island pull use cases")
struct IslandPullUseCasesTests {
    @Test("inputs come out as pulls, and the stream ends with the source")
    func observes() async throws {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandPullInput.self)
        let useCase = DefaultObserveIslandPullUseCase(islandPullSource: StubIslandPullSource(inputs: stream))
        let result = try await useCase.execute()
        [.began, .moved(90), .ended].forEach { (input: IslandPullInput) in continuation.yield(input) }
        continuation.finish()
        var pulls: [IslandPull] = []
        for await pull in result.pulls { pulls.append(pull) }
        #expect(pulls.map(\.phase) == [.pulling, .released])
        #expect(pulls.map(\.isArmed) == [true, true])
    }

    @Test("the tap follows the haptic setting", arguments: [true, false])
    func confirms(playsHapticFeedback: Bool) async throws {
        var preferences = IslandPreferences.default
        preferences.playsHapticFeedback = playsHapticFeedback
        let performer = SpyHapticFeedbackPerformer()
        try await DefaultConfirmIslandPullUseCase(
            hapticFeedbackPerformer: performer,
            islandPreferencesRepository: FakeIslandPreferencesRepository(preferences)
        ).execute()
        #expect(await performer.performCount == (playsHapticFeedback ? 1 : 0))
    }
}

private struct StubIslandPullSource: IslandPullSource {
    let inputs: AsyncStream<IslandPullInput>
    func pullInputs() async -> AsyncStream<IslandPullInput> { inputs }
}

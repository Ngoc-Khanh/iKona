import IKonaApplication
import IKonaDomain
import Testing

@Suite("Media key use cases")
struct MediaKeyUseCasesTests {
    private let source = FakeMediaKeySource()

    @Test("observe streams each press")
    func observePresses() async throws {
        let result = try await DefaultObserveMediaKeysUseCase(mediaKeySource: source).execute()
        var presses = result.presses.makeAsyncIterator()

        await source.press(.previousTrack)
        await source.press(.nextTrack)

        #expect(await presses.next() == .previousTrack)
        #expect(await presses.next() == .nextTrack)
    }

    @Test("observe access streams the current answer, then the one a request brings")
    func observeAccess() async throws {
        let result = try await DefaultObserveMediaKeyAccessUseCase(mediaKeySource: source).execute()
        var answers = result.isGranted.makeAsyncIterator()
        #expect(await answers.next() == false)

        try await DefaultRequestMediaKeyAccessUseCase(mediaKeySource: source).execute()

        #expect(await answers.next() == true)
        #expect(await source.requestCount == 1)
    }
}

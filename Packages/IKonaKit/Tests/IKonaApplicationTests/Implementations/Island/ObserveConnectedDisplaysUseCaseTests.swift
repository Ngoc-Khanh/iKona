import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Connected displays")
struct ObserveConnectedDisplaysUseCaseTests {
    @Test("the connected displays are streamed as they come and go")
    func connected() async throws {
        let builtIn = ConnectedDisplay(id: "built-in", name: "Color LCD")
        let desk = ConnectedDisplay(id: "desk", name: "Studio Display")
        let source = FakeConnectedDisplaySource([builtIn, desk])
        let result = try await DefaultObserveConnectedDisplaysUseCase(connectedDisplaySource: source).execute()
        var displays = result.displays.makeAsyncIterator()
        #expect(await displays.next() == [builtIn, desk])
        await source.connect([builtIn])
        #expect(await displays.next() == [builtIn])
    }
}

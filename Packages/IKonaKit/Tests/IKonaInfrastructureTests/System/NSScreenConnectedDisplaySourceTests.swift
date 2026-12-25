import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("NSScreenConnectedDisplaySource")
struct NSScreenConnectedDisplaySourceTests {
    @Test("the current displays come first, then each change")
    func displays() async {
        let builtIn = ConnectedDisplay(id: "built-in", name: "Color LCD")
        let desk = ConnectedDisplay(id: "desk", name: "Studio Display")
        var connected = [builtIn]
        let source = NSScreenConnectedDisplaySource(current: { connected })
        var displays = await source.displays().makeAsyncIterator()
        #expect(await displays.next() == [builtIn])

        let changed = NSApplication.didChangeScreenParametersNotification
        connected = [builtIn, desk]
        NotificationCenter.default.post(name: changed, object: nil)
        #expect(await displays.next() == [builtIn, desk])
    }

    @Test("a display without a name is called by its size")
    func displayName() {
        let size = CGSize(width: 1920, height: 1200)
        #expect(NSScreen.displayName("Studio Display", size: size) == "Studio Display")
        #expect(NSScreen.displayName(" ", size: size) == "1920 × 1200")
    }
}

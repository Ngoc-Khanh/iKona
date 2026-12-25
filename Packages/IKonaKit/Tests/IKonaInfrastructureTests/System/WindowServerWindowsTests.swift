import CoreGraphics
@testable import IKonaInfrastructure
import Testing

@Suite("WindowServerWindows")
struct WindowServerWindowsTests {
    private let display = CGRect(x: 0, y: 0, width: 1800, height: 1169)
    private let external = CGRect(x: 1800, y: 0, width: 2560, height: 1440)
    private let dockPID: pid_t = 1280

    private func window(pid: pid_t = 500, layer: Int = 0, _ bounds: CGRect) -> WindowServerWindows.Window {
        WindowServerWindows.Window(ownerPID: pid, layer: layer, bounds: bounds)
    }

    @Test("window dictionaries are parsed, and incomplete ones skipped")
    func parsesInfos() {
        let infos: [[String: Any]] = [
            [
                kCGWindowOwnerPID as String: 42,
                kCGWindowLayer as String: 20,
                kCGWindowBounds as String: ["X": 0, "Y": 0, "Width": 1800, "Height": 1169],
            ],
            [kCGWindowOwnerPID as String: 43, kCGWindowLayer as String: 0],
        ]
        #expect(WindowServerWindows(infos: infos).windows == [window(pid: 42, layer: 20, display)])
    }

    @Test("the Dock covering a display at its layer is the Mission Control overlay")
    func overlay() {
        let windows = WindowServerWindows(windows: [window(pid: dockPID, layer: 20, display)])
        #expect(windows.showsMissionControlOverlay(dockPID: dockPID, displays: [display, external]))
    }

    @Test("the Dock strip, another app or another layer is not the overlay")
    func notOverlay() {
        let windows = WindowServerWindows(windows: [
            window(pid: dockPID, layer: 20, CGRect(x: 0, y: 1080, width: 1800, height: 89)),
            window(pid: 77, layer: 20, display),
            window(pid: dockPID, layer: -2_147_483_624, display),
        ])
        #expect(!windows.showsMissionControlOverlay(dockPID: dockPID, displays: [display]))
    }

    @Test("one app window spanning the display is Entire Screen")
    func entireScreen() {
        let windows = WindowServerWindows(windows: [window(display)])
        #expect(windows.hasWindowSpanning(display))
    }

    @Test("Split View halves, a window on another display or above the app layer do not span it")
    func notEntireScreen() {
        let windows = WindowServerWindows(windows: [
            window(CGRect(x: 0, y: 0, width: 896, height: 1169)),
            window(CGRect(x: 904, y: 0, width: 896, height: 1169)),
            window(external),
            window(layer: 25, display),
        ])
        #expect(!windows.hasWindowSpanning(display))
    }
}

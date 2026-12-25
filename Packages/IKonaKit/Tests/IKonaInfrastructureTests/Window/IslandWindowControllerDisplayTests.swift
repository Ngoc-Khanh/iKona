import AppKit
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("IslandWindowController with several displays")
struct IslandWindowControllerDisplayTests {
    @Test("a closed island lets go of its content and nothing brings its panel back")
    func close() async {
        _ = NSApplication.shared
        let screen = ScreenDescriptor(displayID: "desk", frame: CGRect(x: 0, y: 0, width: 1200, height: 800),
                                      isMain: true, notchSize: nil)
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [screen] })
        weak var content: NSView?
        autoreleasepool {
            let view = NSView()
            content = view
            controller.attach(contentView: view, onBackdropAvailabilityChange: { _ in })
        }
        await controller.apply(.compact, monitorPresentationRevision: 0)
        #expect(controller.panel.isVisible)

        await controller.close()
        #expect(!controller.panel.isVisible)
        for _ in 0..<100 where content != nil { try? await Task.sleep(for: .milliseconds(10)) }
        #expect(content == nil)
        await controller.apply(.expanded, monitorPresentationRevision: 1)
        #expect(!controller.panel.isVisible)
    }

    @Test("the island tells where a choice leads without going there")
    func displayForChoice() async {
        _ = NSApplication.shared
        let notch = ScreenDescriptor(displayID: "built-in", frame: CGRect(x: 0, y: 0, width: 1800, height: 1169),
                                     isMain: true, notchSize: CGSize(width: 220, height: 38))
        let desk = ScreenDescriptor(displayID: "desk", frame: CGRect(x: 1800, y: 0, width: 1920, height: 1080),
                                    isMain: false, notchSize: nil)
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, screens: { [notch, desk] })
        await controller.select(.specific(ConnectedDisplay(id: "desk", name: "Studio Display")))
        #expect(await controller.displayID(for: .all) == "built-in")
        #expect(controller.layout?.displayID == "desk")
    }

    @Test("an extra island without its display has no layout, wherever else there is room")
    func missingDisplay() {
        _ = NSApplication.shared
        let controller = IslandWindowController(geometry: IslandGeometry(), glassRenderer: nil, displayID: "unplugged")
        #expect(controller.layout == nil)
    }
}

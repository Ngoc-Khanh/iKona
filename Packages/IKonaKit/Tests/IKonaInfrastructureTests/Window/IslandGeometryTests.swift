import CoreGraphics
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("IslandGeometry")
struct IslandGeometryTests {
    private let geometry = IslandGeometry()
    private let builtIn = ScreenDescriptor(
        frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
        isMain: false,
        notchSize: CGSize(width: 200, height: 32)
    )
    private let external = ScreenDescriptor(
        frame: CGRect(x: 1512, y: 0, width: 1920, height: 1080),
        isMain: true,
        notchSize: nil
    )
    private let secondary = ScreenDescriptor(
        frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080),
        isMain: false,
        notchSize: nil
    )
    // Derived from `IslandMetrics`, so tuning a metric does not break these tests.
    private let side = IslandMetrics.compactSideWidth
    private let minimumExpanded = IslandMetrics.minimumExpandedSize
    private let growth = IslandMetrics.expandedGrowth
    private let margin = IslandMetrics.backdropOutset
    private let resting = IslandMetrics.restingPadding

    @Test("Monitor reserve stays centered and fits a narrow or wide selected display", arguments: [510.0, 1512.0])
    func adornmentReserve(screenWidth: Double) {
        let screen = ScreenDescriptor(frame: CGRect(x: 700, y: 0, width: screenWidth, height: 982),
                                      isMain: true, notchSize: CGSize(width: 220, height: 38))
        let layout = geometry.layout(for: screen)
        let reserved = geometry.panelFrame(for: screen, layout: layout, reservedExpandedSize: layout.expandedSize,
                                           adornmentReserveHalfWidth: 343)
        let expectedWidth: CGFloat = min(696, screenWidth)
        #expect(reserved.width == expectedWidth)
        #expect(reserved.midX == screen.frame.midX)
        #expect(geometry.islandRect(for: .compact, layout: layout, panelFrame: reserved).width == 296)
    }

    @Test("Monitor's droplets never resize the panel, which would draw the island off centre for a frame",
          arguments: [(CGSize?.none, 290.0), (CGSize(width: 220, height: 38), 343.0), (CGSize(width: 185, height: 32), 324.0)])
    func adornmentKeepsPanel(notch: CGSize?, reserve: Double) {
        let screen = ScreenDescriptor(frame: CGRect(x: 0, y: 0, width: 1512, height: 982), isMain: true, notchSize: notch)
        let layout = geometry.layout(for: screen)
        let resting = geometry.panelFrame(for: screen, layout: layout)
        #expect(resting.width >= 2 * reserve)
        #expect(geometry.panelFrame(for: screen, layout: layout, reservedExpandedSize: layout.expandedSize,
                                    adornmentReserveHalfWidth: reserve) == resting)
    }

    @Test("the physical limit leaves margins for spring overshoot and the floating top gap")
    func physicalExpandedLimit() {
        let frame = CGRect(x: 300, y: 100, width: 504, height: 220)
        let floating = ScreenDescriptor(frame: frame, isMain: true, notchSize: nil)
        let notched = ScreenDescriptor(frame: frame, isMain: true, notchSize: CGSize(width: 220, height: 38))
        #expect(geometry.layout(for: floating).maximumExpandedSize == IslandSize(width: 456, height: 190))
        #expect(geometry.layout(for: notched).maximumExpandedSize == IslandSize(width: 456, height: 196))
    }

    @Test("the screen with a notch wins over the main screen")
    func prefersNotch() {
        #expect(geometry.selectScreen([external, builtIn], display: .automatic) == builtIn)
        #expect(geometry.selectScreen([external, builtIn], display: .all) == builtIn, "where the primary island goes")
    }

    @Test("without a notch the main screen is used")
    func fallsBackToMain() {
        #expect(geometry.selectScreen([secondary, external], display: .automatic) == external)
    }

    @Test("without a notch or main screen the first screen is used")
    func fallsBackToFirst() {
        #expect(geometry.selectScreen([secondary], display: .automatic) == secondary)
        #expect(geometry.selectScreen([], display: .automatic) == nil)
    }

    @Test("main display ignores the notch and takes the main screen")
    func mainDisplay() {
        #expect(geometry.selectScreen([external, builtIn], display: .mainDisplay) == external)
    }

    @Test("main display without a main screen takes the first screen")
    func mainDisplayFallsBackToFirst() {
        #expect(geometry.selectScreen([secondary, builtIn], display: .mainDisplay) == secondary)
        #expect(geometry.selectScreen([], display: .mainDisplay) == nil)
    }

    @Test("a chosen display wins over the notch and the main screen, and falls back to automatic without it")
    func specificDisplay() {
        let desk = ScreenDescriptor(displayID: "desk", frame: secondary.frame, isMain: false, notchSize: nil)
        let chosen = IslandDisplay.specific(ConnectedDisplay(id: "desk", name: "Studio Display"))
        #expect(geometry.selectScreen([external, builtIn, desk], display: chosen) == desk)
        #expect(geometry.selectScreen([external, builtIn], display: chosen) == builtIn)
        #expect(geometry.selectScreen([external, secondary], display: chosen) == external)
        #expect(geometry.selectScreen([], display: chosen) == nil)
    }

    @Test("on a notch the compact island is the notch plus content on both sides")
    func notchLayout() {
        let layout = geometry.layout(for: builtIn)
        #expect(layout.notchWidth == 200)
        #expect(layout.compactSize == IslandSize(width: Double(200 + 2 * side), height: 32))
        #expect(layout.expandedSize == IslandSize(width: Double(200 + growth.width), height: Double(minimumExpanded.height)))
        #expect(layout.restingPadding == IslandSize(width: Double(resting.width), height: Double(resting.height)))
    }

    @Test("without a notch the island is a floating pill that expands to the minimum size")
    func floatingLayout() {
        let layout = geometry.layout(for: external)
        #expect(layout.notchWidth == 0)
        #expect(layout.compactSize == IslandSize(width: 200, height: 32))
        #expect(layout.expandedSize == islandSize(minimumExpanded))
    }

    @Test(
        "the expanded island grows with the notch but never below the minimum size",
        arguments: [
            (CGSize(width: 220, height: 38), CGSize(width: 220 + 160, height: 38 + 140)),
            (CGSize(width: 150, height: 30), CGSize(width: 340, height: 176)),
            (CGSize(width: 260, height: 32), CGSize(width: 260 + 160, height: 176)),
        ]
    )
    func expandedSizeFollowsNotch(notch: CGSize, expected: CGSize) {
        let screen = ScreenDescriptor(frame: builtIn.frame, isMain: false, notchSize: notch)
        #expect(geometry.layout(for: screen).expandedSize == islandSize(expected))
    }

    @Test("the panel is centred and fits the compact island and its droplets on a notched screen")
    func panelFrameWithNotch() {
        let layout = geometry.layout(for: builtIn)
        let expanded = layout.expandedSize
        let frame = geometry.panelFrame(for: builtIn, layout: layout)
        let width = layout.compactSize.width + 2 * IslandMetrics.adornmentReserve
        let height = expanded.height + margin + IslandMetrics.pullReserve
        #expect(frame.width >= expanded.width + 2 * margin)
        #expect(frame.midX == builtIn.frame.midX)
        #expect(frame == CGRect(x: 756 - width / 2, y: 982 - height, width: width, height: height))
    }

    @Test("a floating panel fits the compact island and its droplets below the top edge")
    func panelFrameFloating() {
        let layout = geometry.layout(for: external)
        let expanded = layout.expandedSize
        let frame = geometry.panelFrame(for: external, layout: layout)
        let width = layout.compactSize.width + 2 * IslandMetrics.adornmentReserve
        let height = expanded.height + margin + IslandMetrics.pullReserve
        let top = 1080 - IslandMetrics.floatingTopInset
        #expect(frame.width >= expanded.width + 2 * margin)
        #expect(frame.midX == external.frame.midX)
        #expect(frame == CGRect(x: 2472 - width / 2, y: top - height, width: width, height: height))
    }

    @Test("an expanded island wider than the compact island and its droplets sets the panel width")
    func panelFrameWithWiderExpandedIsland() {
        let layout = IslandLayout(
            compactSize: IslandSize(width: 200, height: 32),
            expandedSize: IslandSize(width: 600, height: 176),
            notchWidth: 0
        )
        let frame = geometry.panelFrame(for: external, layout: layout)
        let width = CGFloat(layout.expandedSize.width) + 2 * margin
        #expect(frame.width == width)
        #expect(frame.midX == external.frame.midX)
    }

    @Test("hover includes the top edge but not the right edge or the space above")
    func hoverHitTest() {
        let layout = geometry.layout(for: builtIn)
        let panel = geometry.panelFrame(for: builtIn, layout: layout)
        let rect = geometry.islandRect(for: .compact, layout: layout, panelFrame: panel)
        #expect(IslandGeometry.contains(CGPoint(x: rect.midX, y: builtIn.frame.maxY), in: rect))
        #expect(!IslandGeometry.contains(CGPoint(x: rect.midX, y: rect.maxY + 1), in: rect))
        #expect(IslandGeometry.contains(CGPoint(x: rect.midX, y: rect.midY), in: rect))
        #expect(!IslandGeometry.contains(CGPoint(x: rect.maxX, y: rect.maxY), in: rect))
    }

    @Test("the pointer is over the leading side, the notch or the trailing side; outside it is over none")
    func hoverRegion() {
        let rect = CGRect(x: 100, y: 0, width: 300, height: 32)
        let notch: CGFloat = 200
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 100, y: 10), in: rect, notchWidth: notch) == .leading)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 149, y: 10), in: rect, notchWidth: notch) == .leading)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 150, y: 10), in: rect, notchWidth: notch) == .center)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 349, y: 10), in: rect, notchWidth: notch) == .center)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 350, y: 10), in: rect, notchWidth: notch) == .trailing)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 400, y: 10), in: rect, notchWidth: notch) == nil)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 250, y: -1), in: rect, notchWidth: notch) == nil)
    }

    @Test("a revealed preview row keeps the icon being inspected until the pointer leaves")
    func hoverAcrossCompactExtent() {
        // The top row occupies x:100..<400, y:200...232, with the notch centred at x:250.
        let row = CGRect(x: 100, y: 200, width: 300, height: 32)
        func region(_ x: CGFloat, _ y: CGFloat, from previous: IslandHoverRegion?) -> IslandHoverRegion? {
            IslandGeometry.hoverRegion(
                of: CGPoint(x: x, y: y), in: row, notchWidth: 200,
                leading: 20, trailing: 5, bottom: 44, previous: previous
            )
        }
        // Asymmetric side growth must not shift the physical notch or swap its adjacent controls.
        #expect(region(80, 220, from: nil) == .leading)
        #expect(region(404, 220, from: .leading) == .trailing)
        #expect(region(150, 220, from: .leading) == .center)
        #expect(region(350, 220, from: .center) == .trailing)
        #expect(region(250, 156, from: .leading) == .leading)
        #expect(region(105, 175, from: .trailing) == .trailing)
        #expect(region(250, 155, from: .leading) == nil)
        #expect(region(405, 175, from: .trailing) == nil)
    }

    @Test("without a notch the island splits into two halves")
    func hoverRegionWithoutNotch() {
        let rect = CGRect(x: 0, y: 0, width: 200, height: 32)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 99, y: 10), in: rect, notchWidth: 0) == .leading)
        #expect(IslandGeometry.hoverRegion(of: CGPoint(x: 100, y: 10), in: rect, notchWidth: 0) == .trailing)
    }

    @Test("the island rect follows the mode; a hidden island is the padded notch, or empty without one")
    func islandRect() {
        let layout = geometry.layout(for: builtIn)
        let expanded = layout.expandedSize
        let panel = geometry.panelFrame(for: builtIn, layout: layout)
        let compactWidth = 200 + 2 * side
        #expect(geometry.islandRect(for: .compact, layout: layout, panelFrame: panel)
            == CGRect(x: 756 - compactWidth / 2, y: 950, width: compactWidth, height: 32))
        #expect(geometry.islandRect(for: .expanded, layout: layout, panelFrame: panel)
            == CGRect(x: 756 - expanded.width / 2, y: 982 - expanded.height, width: expanded.width, height: expanded.height))
        let restingWidth = 200 + resting.width
        let restingHeight = 32 + resting.height
        #expect(geometry.islandRect(for: .hidden, layout: layout, panelFrame: panel)
            == CGRect(x: 756 - restingWidth / 2, y: 982 - restingHeight, width: restingWidth, height: restingHeight))
        // Content that asks for a smaller expanded island hangs from the same top centre of the same panel.
        let card = layout.withExpandedSize(fitting: IslandSize(width: 344, height: 96))
        #expect(geometry.islandRect(for: .expanded, layout: card, panelFrame: panel)
            == CGRect(x: 756 - 172, y: 982 - 96, width: 344, height: 96))
        let floating = geometry.layout(for: external)
        let floatingPanel = geometry.panelFrame(for: external, layout: floating)
        #expect(geometry.islandRect(for: .compact, layout: floating, panelFrame: floatingPanel).midX == external.frame.midX)
        #expect(geometry.islandRect(for: .expanded, layout: floating, panelFrame: floatingPanel).midX == external.frame.midX)
        #expect(geometry.islandRect(for: .hidden, layout: floating, panelFrame: floatingPanel) == .zero)
    }

    private func islandSize(_ size: CGSize) -> IslandSize {
        IslandSize(width: Double(size.width), height: Double(size.height))
    }
}

#if DEBUG
import Foundation
import IKonaDomain
@testable import IKonaPresentation
import IKonaPresentationTestSupport
import SwiftUI
import Testing

@MainActor
@Suite("Compact pill")
struct IslandPillTests {
    private let floating = IslandLayout(compactSize: .init(width: 200, height: 32),
                                        expandedSize: .init(width: 340, height: 176), notchWidth: 0)
    private let notched = IslandLayout(compactSize: .init(width: 296, height: 38),
                                       expandedSize: .init(width: 380, height: 178), notchWidth: 220)

    @Test("a pill is as wide as its two sides, their insets and a 24 pt gap", arguments: [(20.0, 78.0), (35, 108), (31, 100)])
    func width(contentWidth: Double, expected: Double) {
        let layout = IslandPill.layout(floating, contentWidth: contentWidth, roomBelow: 0)
        #expect(layout.compactSize == IslandSize(width: expected, height: 32))
        #expect(layout.size(for: .hidden).width == expected)
        #expect(layout.expandedSize == floating.expandedSize)
    }

    @Test("a line below keeps the full width, and nothing grows past it")
    func fullWidth() {
        #expect(IslandPill.layout(floating, contentWidth: 20, roomBelow: 44) == floating)
        #expect(IslandPill.layout(floating, contentWidth: 300, roomBelow: 0) == floating)
    }

    @Test("content never changes the island beside a notch")
    func notch() {
        #expect(IslandPill.layout(notched, contentWidth: 20, roomBelow: 0) == notched)
    }

    @Test("the row leaves 24 pt between two sides that fill their width")
    func gap() throws {
        let layout = IslandPill.layout(floating, contentWidth: 20, roomBelow: 0)
        let activity = IslandActivity(id: "bars", kind: "bars", priority: .normal, startedAt: .distantPast)
        let renderer = ImageRenderer(content: IslandCompactLayer(
            provider: BarsProvider(), activity: activity, layout: layout, mode: .compact, extent: .zero,
            hoverRegion: nil, onExtentChange: { _ in }, open: {}
        ))
        let image = try #require(renderer.cgImage)
        #expect(image.width == 78)
        let drawn = try IslandPillRow.drawnColumns(of: image)
        #expect(drawn == Array(7..<27) + Array(51..<71))
    }
}

@MainActor
private struct BarsProvider: IslandContentProvider {
    let kind: IslandActivityKind = "bars"
    func compactLeading(for activity: IslandActivity) -> AnyView { bar }
    func compactTrailing(for activity: IslandActivity) -> AnyView { bar }
    func expanded(for activity: IslandActivity, actions: IslandContentActions) -> AnyView { AnyView(EmptyView()) }
    private var bar: AnyView { AnyView(Color.white.frame(height: 10)) }
}
#endif

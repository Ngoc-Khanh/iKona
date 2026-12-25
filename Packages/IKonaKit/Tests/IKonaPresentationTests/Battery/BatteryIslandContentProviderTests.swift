import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("BatteryIslandContentProvider")
struct BatteryIslandContentProviderTests {
    private let provider = BatteryIslandContentProvider(
        viewModel: BatteryPreviewSupport.viewModel(BatteryPreviewSupport.timeToFull)
    )

    private func activity(_ style: IslandAlertStyle, id: String = "preview") -> IslandActivity {
        IslandActivity(id: id, kind: .battery, priority: .high, startedAt: .distantPast, alertStyle: style)
    }

    @Test("the compact notice waits for its snapshot before it asks for room")
    func compactRoom() {
        #expect(provider.compactEntryExtent(for: activity(.compact, id: "unknown")) == nil)
        #expect(provider.compactEntryExtent(for: activity(.expanded)) == .zero)
    }

    @Test("a compact notice opens a wider card, so a click on its content stays inside")
    func cardWidth() {
        #expect(provider.expandedExtent(for: activity(.compact))?.leading == BatteryCompactMetrics.sideRoom)
        #expect(provider.expandedExtent(for: activity(.expanded))?.leading == 32)
    }
}

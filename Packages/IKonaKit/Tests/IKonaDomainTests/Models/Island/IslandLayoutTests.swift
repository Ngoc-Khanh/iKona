import IKonaDomain
import Testing

@Suite("IslandLayout")
struct IslandLayoutTests {
    private let notched = IslandLayout(
        compactSize: IslandSize(width: 320, height: 32),
        expandedSize: IslandSize(width: 420, height: 180),
        notchWidth: 200
    )
    private let floating = IslandLayout(
        compactSize: IslandSize(width: 200, height: 32),
        expandedSize: IslandSize(width: 420, height: 180),
        notchWidth: 0
    )

    @Test("a layout has a notch when the notch width is positive")
    func hasNotch() {
        #expect(notched.hasNotch)
        #expect(!floating.hasNotch)
    }

    @Test("compact and expanded modes use their sizes")
    func visibleSizes() {
        #expect(notched.size(for: .compact) == IslandSize(width: 320, height: 32))
        #expect(notched.size(for: .expanded) == IslandSize(width: 420, height: 180))
    }

    @Test("a hidden island shrinks to the notch")
    func hiddenWithNotch() {
        #expect(notched.size(for: .hidden) == IslandSize(width: 200, height: 32))
    }

    @Test("resting padding grows the hidden island beyond the notch, and only that mode")
    func restingPadding() {
        let padded = IslandLayout(
            compactSize: IslandSize(width: 320, height: 32),
            expandedSize: IslandSize(width: 420, height: 180),
            notchWidth: 200,
            restingPadding: IslandSize(width: 12, height: 2)
        )

        #expect(padded.size(for: .hidden) == IslandSize(width: 212, height: 34))
        #expect(padded.size(for: .compact) == IslandSize(width: 320, height: 32))
    }

    @Test("a hidden island without a notch keeps the compact size")
    func hiddenWithoutNotch() {
        #expect(floating.size(for: .hidden) == IslandSize(width: 200, height: 32))
    }

    @Test("only opt-in requests can grow beyond the standard expanded size")
    func preferredExpansion() {
        let layout = IslandLayout(
            compactSize: IslandSize(width: 296, height: 38),
            expandedSize: IslandSize(width: 380, height: 178),
            notchWidth: 220,
            maximumExpandedSize: IslandSize(width: 456, height: 190)
        )
        let request = IslandSize(width: 480, height: 200)
        let limit = IslandSize(width: 456, height: 190)
        #expect(layout.resolvedExpandedSize(fitting: request, permitsGrowth: false) == layout.expandedSize)
        #expect(layout.resolvedExpandedSize(fitting: request, permitsGrowth: true) == limit)
        #expect(layout.withExpandedSize(fitting: request).expandedSize == limit)
        #expect(layout.withExpandedSize(fitting: request).maximumExpandedSize == limit)
        #expect(layout.resolvedExpandedSize(fitting: IslandSize(width: 450, height: 10), permitsGrowth: true)
            == IslandSize(width: 450, height: 38))
    }

    @Test("content can ask for a smaller expanded island, kept between the compact and the standard size")
    func fittedExpandedSize() {
        let card = notched.withExpandedSize(fitting: IslandSize(width: 344, height: 96))
        #expect(card.expandedSize == IslandSize(width: 344, height: 96))
        #expect(card.size(for: .expanded) == IslandSize(width: 344, height: 96))
        #expect(card.compactSize == notched.compactSize)
        #expect(card.notchWidth == notched.notchWidth)

        let tooLarge = notched.withExpandedSize(fitting: IslandSize(width: 900, height: 400))
        #expect(tooLarge.expandedSize == IslandSize(width: 420, height: 180))
        let tooSmall = notched.withExpandedSize(fitting: IslandSize(width: 100, height: 10))
        #expect(tooSmall.expandedSize == IslandSize(width: 320, height: 32))
    }

    @Test("a pill can be narrower while its card and limits stay")
    func compactWidth() {
        let pill = floating.withCompactWidth(78)
        #expect(pill.size(for: .compact) == IslandSize(width: 78, height: 32))
        #expect(pill.size(for: .hidden) == IslandSize(width: 78, height: 32))
        #expect(pill.expandedSize == floating.expandedSize)
        #expect(pill.maximumExpandedSize == floating.maximumExpandedSize)
        #expect(pill.revision == floating.revision)
    }
}

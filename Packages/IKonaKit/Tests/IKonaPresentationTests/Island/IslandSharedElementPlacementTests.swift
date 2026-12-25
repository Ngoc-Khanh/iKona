import CoreGraphics
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Shared element placement")
struct IslandSharedElementPlacementTests {
    private let compact = IslandSharedElementSlotFrame(frame: CGRect(x: -135, y: 9, width: 20, height: 20),
                                                       cornerRadius: 5)
    private let expanded = IslandSharedElementSlotFrame(frame: CGRect(x: -172, y: 18, width: 56, height: 56),
                                                        cornerRadius: 14)

    private func resolve(
        _ mode: IslandMode, last: IslandMode = .compact, compact: IslandSharedElementSlotFrame?
    ) -> IslandSharedElementPlacement? {
        .resolve(compact: compact, expanded: expanded, contentMode: mode, lastDrawnMode: last)
    }

    @Test("each mode takes its own slot")
    func slotPerMode() {
        #expect(resolve(.compact, compact: compact) == .init(slot: compact, mode: .compact, isVisible: true))
        #expect(resolve(.expanded, compact: compact) == .init(slot: expanded, mode: .expanded, isVisible: true))
    }

    @Test("hidden, it stays in the slot it was last drawn in")
    func hidden() {
        #expect(resolve(.hidden, last: .compact, compact: compact)
            == .init(slot: compact, mode: .compact, isVisible: false))
        #expect(resolve(.hidden, last: .expanded, compact: compact)
            == .init(slot: expanded, mode: .expanded, isVisible: false))
    }

    @Test("an open card held for another activity keeps its elements while the island collapses")
    func heldCard() {
        func sharedMode(_ mode: IslandMode, last: IslandMode, isHeld: Bool) -> IslandMode {
            IslandSharedElementPlacement.contentMode(mode, lastDrawnMode: last, isHeld: isHeld)
        }
        #expect(sharedMode(.compact, last: .expanded, isHeld: true) == .hidden)
        // Closing the card without a swap still sends the element home.
        #expect(sharedMode(.compact, last: .expanded, isHeld: false) == .compact)
        // A held compact row fades as a whole, so its element stays visible with it.
        #expect(sharedMode(.compact, last: .compact, isHeld: true) == .compact)
        #expect(sharedMode(.expanded, last: .expanded, isHeld: true) == .expanded)
    }

    @Test("home content has no compact origin")
    func homeOnly() {
        #expect(resolve(.hidden, last: .compact, compact: nil)
            == .init(slot: expanded, mode: .expanded, isVisible: false))
        #expect(resolve(.compact, compact: nil) == nil)
    }

    @Test("a slot is measured from the layer's centre and top")
    func coordinates() {
        // A 20 pt slot 23 pt right and 9 pt below the origin of a 296 × 38 layer.
        let frame = IslandSharedElementSlotFrame.centred(
            slot: CGSize(width: 20, height: 20), layer: CGRect(x: -23, y: -9, width: 296, height: 38)
        )
        #expect(frame == CGRect(x: -125, y: 9, width: 20, height: 20))
    }

    @Test("with Reduce Motion each place is a new view, so nothing travels")
    func reduceMotion() {
        #expect(IslandSharedElementPlacement.identity(of: .compact, reduceMotion: false) == nil)
        #expect(IslandSharedElementPlacement.identity(of: .expanded, reduceMotion: false) == nil)
        #expect(IslandSharedElementPlacement.identity(of: .compact, reduceMotion: true)
            != IslandSharedElementPlacement.identity(of: .expanded, reduceMotion: true))
    }
}

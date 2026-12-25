import IKonaDomain
@testable import IKonaPresentation
import SwiftUI
import Testing

@Suite("IslandAnimation")
@MainActor
struct IslandAnimationTests {
    @Test("expanding uses a spring that overshoots")
    func expandSpring() {
        #expect(IslandAnimation.modeChange(to: .expanded, reduceMotion: false) == .spring(duration: 0.45, bounce: 0.4))
    }

    @Test("collapsing and hiding settle without overshoot", arguments: [IslandMode.compact, .hidden])
    func collapseSpring(mode: IslandMode) {
        #expect(IslandAnimation.modeChange(to: mode, reduceMotion: false) == .spring(duration: 0.4, bounce: 0))
    }

    @Test("appearing content follows the outline after a short delay; leaving content fades at once")
    func contentReveal() {
        #expect(IslandAnimation.contentReveal(appearing: true, reduceMotion: false)
            == .spring(duration: 0.3, bounce: 0).delay(0.06))
        #expect(IslandAnimation.contentReveal(appearing: false, reduceMotion: false) == .easeOut(duration: 0.15))
        #expect(IslandAnimation.contentReveal(appearing: true, reduceMotion: true) == .easeInOut(duration: 0.2))
        #expect(IslandAnimation.contentReveal(appearing: false, reduceMotion: true) == .easeInOut(duration: 0.2))
    }

    @Test("Reduce Motion gets a short ease in every direction", arguments: [IslandMode.compact, .expanded, .hidden])
    func reduceMotion(mode: IslandMode) {
        #expect(IslandAnimation.modeChange(to: mode, reduceMotion: true) == .easeInOut(duration: 0.2))
    }

    @Test("hovering swells the island with a quick spring that does not overshoot")
    func hoverSpring() {
        #expect(IslandAnimation.hover(reduceMotion: false) == .spring(duration: 0.35, bounce: 0))
        #expect(IslandAnimation.hover(reduceMotion: true) == .easeInOut(duration: 0.2))
    }

    @Test("room below opens with a slight bounce and settles back without one")
    func compactExtentSpring() {
        let peek = IslandCompactExtent(bottom: 44)
        #expect(IslandAnimation.compactExtentChange(from: .zero, to: peek, reduceMotion: false) == .spring(duration: 0.3, bounce: 0.2))
        #expect(IslandAnimation.compactExtentChange(from: peek, to: .zero, reduceMotion: false) == .spring(duration: 0.35, bounce: 0))
        #expect(IslandAnimation.compactExtentChange(from: .zero, to: peek, reduceMotion: true) == .easeInOut(duration: 0.2))
    }

    @Test("a stretch to one side eases out both ways, a little slower than the peek")
    func compactExtentSideEase() {
        let side = IslandCompactExtent(trailing: 36)
        #expect(IslandAnimation.compactExtentChange(from: .zero, to: side, reduceMotion: false) == .spring(duration: 0.45, bounce: 0))
        #expect(IslandAnimation.compactExtentChange(from: side, to: .zero, reduceMotion: false) == .spring(duration: 0.45, bounce: 0))
        #expect(IslandAnimation.compactExtentChange(from: side, to: .zero, reduceMotion: true) == .easeInOut(duration: 0.2))
    }

    @Test("compact content steps start as the island finishes opening, 0.05 s apart, with a short spring")
    func entranceSteps() {
        #expect(IslandAnimation.entranceStep(0, reduceMotion: false) == .spring(duration: 0.4, bounce: 0.25).delay(0.1))
        #expect(IslandAnimation.entranceStep(2, reduceMotion: false) == .spring(duration: 0.4, bounce: 0.25).delay(0.2))
        #expect(IslandAnimation.entranceStep(-1, reduceMotion: false) == .spring(duration: 0.4, bounce: 0.25).delay(0.1))
    }

    @Test("with Reduce Motion a compact content step is there at once")
    func entranceStepReduceMotion() {
        #expect(IslandAnimation.entranceStep(1, reduceMotion: true) == nil)
        #expect(IslandAnimation.meterFill(reduceMotion: true) == nil)
        #expect(IslandAnimation.meterFill(reduceMotion: false) == .spring(duration: 0.9, bounce: 0).delay(0.25))
    }

    @Test("hovering swells the island more in height than in width")
    func hoverScale() {
        #expect(IslandAnimation.hoverScale == CGSize(width: 1.09, height: 1.15))
    }

    @Test("the lock indicator opens and closes like a compact handoff, and only fades without a notch or motion")
    func lockIndicator() {
        #expect(IslandAnimation.lockIndicator(presented: true, fades: false) == IslandAnimation.compactHandoffOpen)
        #expect(IslandAnimation.lockIndicator(presented: false, fades: false) == IslandAnimation.compactHandoffClose)
        #expect(IslandAnimation.lockIndicator(presented: true, fades: true) == .easeInOut(duration: 0.2))
        #expect(IslandAnimation.lockIndicator(presented: false, fades: true) == .easeInOut(duration: 0.2))
    }
}

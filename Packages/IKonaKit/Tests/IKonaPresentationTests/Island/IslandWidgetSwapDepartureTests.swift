import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Leaving an expanded card or compact Monitor")
struct IslandWidgetSwapDepartureTests {
    private let monitor = IslandActivity(id: "monitor", kind: .monitor, priority: .normal, startedAt: .distantPast)
    private let music = IslandActivity(id: "music", kind: .music, priority: .normal, startedAt: .distantPast)
    private let notice = IslandActivity(id: "notice", kind: "test-notice", priority: .high, startedAt: .distantPast)

    private func showing(_ activity: IslandActivity, _ mode: IslandMode) -> IslandWidgetSwap {
        var swap = IslandWidgetSwap()
        swap.update(activity, mode: mode, reduceMotion: false, declaredExtent: .init(leading: 42, trailing: 37))
        return swap
    }

    @Test("closing an expanded card keeps it while the outline collapses to the next card's size, then reveals that card")
    func collapsesBeforeRevealing() throws {
        var swap = showing(monitor, .expanded)
        let closing = swap.update(music, mode: .compact, reduceMotion: false, declaredExtent: .init(trailing: 20))
        let ticket = try #require(closing)
        #expect(swap.activity == monitor && swap.handoff == .collapse)
        #expect(swap.extent == .init(trailing: 20))
        swap.finish(ticket)
        #expect(swap.activity == music && swap.handoff == nil)
        #expect(swap.extent == .init(trailing: 20))
    }

    @Test("with nothing left to show, the expanded card collapses behind the notch before it goes")
    func collapsesToIdle() throws {
        var swap = showing(monitor, .expanded)
        let closing = swap.update(nil, mode: .hidden, reduceMotion: false)
        let ticket = try #require(closing)
        #expect(swap.activity == monitor && swap.handoff == .collapse)

        swap.update(music, mode: .compact, reduceMotion: false)
        #expect(swap.activity == monitor && swap.handoff == .collapse)
        swap.finish(ticket)
        #expect(swap.activity == music && !swap.isClosing)
    }

    @Test("reopening, expanding, concealing or locking interrupts the collapse at once",
          arguments: [("monitor", IslandMode.compact), ("music", .expanded), ("music", .hidden), ("lock", .compact)])
    func interruptions(id: String, mode: IslandMode) throws {
        let lock = IslandActivity(id: "lock", kind: .lockScreen, priority: .critical, startedAt: .distantPast)
        let next = try #require([monitor, music, lock].first { $0.id == id })
        var swap = showing(monitor, .expanded)
        let closing = swap.update(music, mode: .compact, reduceMotion: false)
        let ticket = try #require(closing)
        swap.update(next, mode: mode, reduceMotion: false)
        #expect(swap.activity == next && !swap.isClosing)
        swap.finish(ticket)
        #expect(swap.activity == next)
    }

    @Test("after the lock screen the island waits closed on the notch, so the next widget opens without a pinch")
    func leavesTheLockScreen() {
        let lock = IslandActivity(id: "lock", kind: .lockScreen, priority: .critical, startedAt: .distantPast)
        var swap = showing(music, .compact)
        #expect(!swap.isOnNotch)
        swap.update(lock, mode: .compact, reduceMotion: false)
        #expect(swap.isOnNotch && !swap.isClosing)
        let closing = swap.update(music, mode: .compact, reduceMotion: false)
        #expect(closing == nil)
        #expect(swap.activity == music && !swap.isOnNotch && !swap.isClosing)
    }

    @Test("compact Monitor hands off without pinching: the outline goes straight to the next card's size")
    func directHandoff() throws {
        var swap = showing(monitor, .compact)
        let closing = swap.update(notice, mode: .compact, reduceMotion: false, declaredExtent: .init(bottom: 20))
        let ticket = try #require(closing)
        #expect(swap.activity == monitor && swap.handoff == .direct)
        #expect(swap.extent == .init(bottom: 20))
        swap.finish(ticket)
        #expect(swap.activity == notice && swap.extent == .init(bottom: 20))
    }

    @Test("opening Monitor over another widget still pinches")
    func openingStillPinches() {
        var swap = showing(music, .compact)
        swap.update(monitor, mode: .compact, reduceMotion: false)
        #expect(swap.handoff == .pinch && swap.extent == .zero)
    }

    @Test("a plain collapse of the same card, a swap while expanded and Reduce Motion never wait")
    func directUpdates() {
        for (next, mode, reduceMotion) in [
            (monitor, IslandMode.compact, false), (music, .expanded, false), (music, .compact, true),
        ] {
            var swap = showing(monitor, .expanded)
            let closing = swap.update(next, mode: mode, reduceMotion: reduceMotion)
            #expect(closing == nil && swap.activity == next && !swap.isClosing)
        }
    }

    @Test("after a collapse or direct handoff the next card shows at once; after a pinch it waits for the sides")
    func revealAfterHandoff() throws {
        for (from, mode, expected) in [
            (monitor, IslandMode.expanded, IslandWidgetSwap.Handoff.collapse), (monitor, .compact, .direct),
            (music, .compact, .pinch),
        ] {
            var swap = showing(from, mode)
            let closing = swap.update(notice, mode: .compact, reduceMotion: false)
            swap.finish(try #require(closing))
            #expect(swap.arrival == expected)
            let early = IslandSwapVisibility.opacity(openness: 0.4, closing: nil, arrival: swap.arrival)
            #expect((early > 0) == (expected != .pinch))
        }
    }

    @Test("a collapsing card fades with the outline, slower than ordinary leaving content and gone before the next card")
    func collapseFade() {
        #expect(IslandSwapVisibility.opacity(openness: 0.4, closing: .collapse) == 1)
        let late = IslandSwapVisibility.opacity(openness: 0.15, closing: .collapse)
        #expect(late > 0 && late < 1)
        // The next card fades in from here, so the outgoing one has to end at nothing.
        #expect(IslandSwapVisibility.opacity(openness: 0, closing: .collapse) == 0)
        #expect(IslandAnimation.expandedContent(isExpanded: false, isHeld: true, reduceMotion: false)
            == .easeInOut(duration: 0.28))
        #expect(IslandAnimation.expandedContent(isExpanded: false, isHeld: false, reduceMotion: false)
            == IslandAnimation.contentReveal(appearing: false, reduceMotion: false))
    }
}

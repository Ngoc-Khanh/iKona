import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Compact adornment departure")
struct IslandAdornmentDepartureTests {
    private typealias Frame = IslandAdornmentDeparture.Frame

    private let notice = IslandActivity(id: "notice", kind: "test-notice", priority: .high, startedAt: .distantPast)
    private let music = IslandActivity(id: "music", kind: .music, priority: .normal, startedAt: .distantPast)

    private func showingNotice() -> IslandAdornmentDeparture {
        var departure = IslandAdornmentDeparture()
        departure.update(Frame(activity: notice, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        return departure
    }

    @Test("closing waits with the outgoing compact island until the adornment is back in")
    func closingWaits() {
        var departure = showingNotice()
        departure.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(departure.isHolding)
        #expect(departure.shown == Frame(activity: notice, mode: .compact))

        departure.release()
        #expect(!departure.isHolding)
        #expect(departure.shown == Frame(activity: nil, mode: .hidden))
    }

    @Test("a handoff to another activity waits too, then shows the latest request")
    func handoffWaits() {
        var departure = showingNotice()
        departure.update(Frame(activity: music, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(departure.shown == Frame(activity: notice, mode: .compact))
        departure.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(departure.shown == Frame(activity: notice, mode: .compact))

        departure.release()
        #expect(departure.shown == Frame(activity: nil, mode: .hidden))
    }

    @Test("without an adornment out, changes show at once")
    func noAdornment() {
        var departure = IslandAdornmentDeparture()
        departure.update(Frame(activity: notice, mode: .compact), adornmentIsOut: false, keepsIslandOnScreen: true)
        departure.update(Frame(activity: music, mode: .compact), adornmentIsOut: false, keepsIslandOnScreen: true)
        #expect(!departure.isHolding)
        #expect(departure.shown == Frame(activity: music, mode: .compact))
    }

    @Test("opening the island, or the same activity returning, never waits")
    func expandingAndReturning() {
        var opening = showingNotice()
        opening.update(Frame(activity: notice, mode: .expanded), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(!opening.isHolding)
        #expect(opening.shown == Frame(activity: notice, mode: .expanded))

        var returning = showingNotice()
        returning.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: true)
        returning.update(Frame(activity: notice, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(!returning.isHolding)
        #expect(returning.shown == Frame(activity: notice, mode: .compact))

        var openedWhileHeld = showingNotice()
        openedWhileHeld.update(Frame(activity: music, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        openedWhileHeld.update(Frame(activity: music, mode: .expanded), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(!openedWhileHeld.isHolding)
        #expect(openedWhileHeld.shown == Frame(activity: music, mode: .expanded))
    }

    @Test("an island that leaves the screen when hidden closes at once")
    func floatingIslandHides() {
        var departure = IslandAdornmentDeparture()
        departure.update(Frame(activity: notice, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: false)
        departure.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: false)
        #expect(!departure.isHolding)
        #expect(departure.shown == Frame(activity: nil, mode: .hidden))
    }

    @Test("an update of the same activity in place does not wait")
    func sameActivityUpdate() {
        var departure = showingNotice()
        departure.update(Frame(activity: notice, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(!departure.isHolding)
    }

    @Test("a stale safety ticket does not release a later hold")
    func staleTicket() {
        var departure = showingNotice()
        let first = departure.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: true)
        departure.update(Frame(activity: notice, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        let second = departure.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(first != nil && second != nil && first != second)

        departure.release(first ?? 0)
        #expect(departure.isHolding)
        departure.release(second ?? 0)
        #expect(!departure.isHolding)
    }
}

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

    @Test("closing Monitor on a floating display holds long enough to retract; concealment does not hold")
    func floatingMonitorDeparture() {
        var departure = IslandAdornmentDeparture()
        let monitor = IslandActivity(id: "monitor", kind: .monitor, priority: .normal, startedAt: .distantPast)
        departure.update(Frame(activity: monitor, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: false)
        departure.update(Frame(activity: nil, mode: .hidden), adornmentIsOut: true, keepsIslandOnScreen: false)
        #expect(departure.isHolding)
        departure.update(Frame(activity: monitor, mode: .hidden, isConcealed: true),
                         adornmentIsOut: true, keepsIslandOnScreen: false)
        #expect(!departure.isHolding)
    }

    @Test("lock preemption cancels an in-progress Monitor departure")
    func lockPreemptionDoesNotHold() {
        var departure = IslandAdornmentDeparture()
        let monitor = IslandActivity(id: "monitor", kind: .monitor, priority: .normal, startedAt: .distantPast)
        let lock = IslandActivity(id: "lock", kind: .lockScreen, priority: .critical, startedAt: .distantPast)
        departure.update(Frame(activity: monitor, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        departure.update(Frame(activity: notice, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(departure.isHolding)
        departure.update(Frame(activity: lock, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(!departure.isHolding)
        #expect(departure.shown.activity == lock)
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

    @Test("a leaving alert waits for the droplet to start back")
    func dropletLead() {
        var departure = IslandAdornmentDeparture()
        let card = Frame(activity: notice, mode: .expanded, asideID: "music")
        departure.update(card, adornmentIsOut: false, keepsIslandOnScreen: true)
        let ticket = departure.update(Frame(activity: music, mode: .compact), adornmentIsOut: false, keepsIslandOnScreen: true)
        #expect(ticket != nil)
        #expect(departure.wait == IslandAdornmentDeparture.dropletLead)
        #expect(departure.shown == card)
        departure.releaseAdornment()
        #expect(departure.shown == card)
        departure.release()
        #expect(departure.shown == Frame(activity: music, mode: .compact))
    }

    @Test("Reduce Motion, a new alert and an ended aside do not wait")
    func dropletDoesNotWait() {
        let card = Frame(activity: notice, mode: .expanded, asideID: "music")
        var departure = IslandAdornmentDeparture()
        departure.update(card, adornmentIsOut: false, keepsIslandOnScreen: true)
        let back = Frame(activity: music, mode: .compact)
        #expect(departure.update(back, adornmentIsOut: false, keepsIslandOnScreen: true, reduceMotion: true) == nil)
        #expect(departure.shown == back)

        departure.update(card, adornmentIsOut: false, keepsIslandOnScreen: true)
        departure.update(back, adornmentIsOut: false, keepsIslandOnScreen: true)
        let next = Frame(activity: notice, mode: .compact, asideID: "music")
        departure.update(next, adornmentIsOut: false, keepsIslandOnScreen: true)
        #expect(departure.shown == next)
        #expect(!departure.isHolding)

        let alone = Frame(activity: notice, mode: .compact)
        departure.update(alone, adornmentIsOut: false, keepsIslandOnScreen: true)
        #expect(departure.shown == alone)
    }

    @Test("a leaving compact alert with its own adornment out waits for it, not only for the droplet lead")
    func adornmentOutranksDropletLead() {
        var departure = IslandAdornmentDeparture()
        let alert = Frame(activity: notice, mode: .compact, asideID: "music")
        departure.update(alert, adornmentIsOut: true, keepsIslandOnScreen: true)
        departure.update(Frame(activity: music, mode: .compact), adornmentIsOut: true, keepsIslandOnScreen: true)
        #expect(departure.wait == IslandAdornmentDeparture.maximumWait)
        #expect(departure.shown == alert)

        departure.releaseAdornment()
        #expect(departure.shown == Frame(activity: music, mode: .compact))
    }

    @Test("another alert taking over does not wait, even one of the aside's own kind")
    func secondAlertDoesNotWait() {
        let limit = IslandActivity(id: "limit", kind: .music, priority: .high, startedAt: .distantPast,
                                   alertStyle: .compact)
        var departure = IslandAdornmentDeparture()
        departure.update(Frame(activity: notice, mode: .expanded, asideID: "music"),
                         adornmentIsOut: false, keepsIslandOnScreen: true)
        let next = Frame(activity: limit, mode: .compact)
        #expect(departure.update(next, adornmentIsOut: false, keepsIslandOnScreen: true) == nil)
        #expect(departure.shown == next)
    }

    @Test("concealment during the droplet's lead shows at once")
    func concealDuringDropletLead() {
        var departure = IslandAdornmentDeparture()
        departure.update(Frame(activity: notice, mode: .expanded, asideID: "music"),
                         adornmentIsOut: false, keepsIslandOnScreen: true)
        let ticket = departure.update(Frame(activity: music, mode: .compact),
                                      adornmentIsOut: false, keepsIslandOnScreen: true)
        #expect(departure.isHolding)
        let concealed = Frame(activity: music, mode: .hidden, isConcealed: true)
        departure.update(concealed, adornmentIsOut: false, keepsIslandOnScreen: true)
        #expect(!departure.isHolding)
        #expect(departure.shown == concealed)
        departure.release(ticket ?? 0)
        #expect(departure.shown == concealed)
    }
}

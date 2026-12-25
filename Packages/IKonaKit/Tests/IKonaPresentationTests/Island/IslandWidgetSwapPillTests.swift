import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Pill width during a handoff")
struct IslandWidgetSwapPillTests {
    private let music = IslandActivity(id: "music", kind: .music, priority: .low, startedAt: .distantPast)
    private let other = IslandActivity(id: "other", kind: "other-widget", priority: .normal, startedAt: .distantPast)
    private let monitor = IslandActivity(id: "monitor", kind: .monitor, priority: .low, startedAt: .distantPast)
    private let alert = IslandActivity(id: "alert", kind: .battery, priority: .high, startedAt: .distantPast,
                                       alertStyle: .compact)
    private let room = IslandCompactExtent(leading: 54, trailing: 54)

    private func swap(showing activity: IslandActivity, width: CGFloat, extent: IslandCompactExtent = .zero) -> IslandWidgetSwap {
        var swap = IslandWidgetSwap()
        swap.update(activity, mode: .compact, reduceMotion: false, declaredExtent: extent, contentWidth: width)
        return swap
    }

    @Test("a pinch keeps the outgoing row in place and opens to the incoming width")
    func pinch() throws {
        var swap = swap(showing: music, width: 20)
        let closing = swap.update(other, mode: .compact, reduceMotion: false, contentWidth: 25)
        let ticket = try #require(closing)
        #expect(swap.handoff == .pinch && swap.contentWidth == 20)
        swap.finish(ticket)
        #expect(swap.contentWidth == 25)
    }

    @Test("a glide heads for the incoming width once its room is known")
    func glide() throws {
        var swap = swap(showing: music, width: 20)
        let closing = swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: nil, contentWidth: 25)
        _ = try #require(closing)
        #expect(swap.handoff == .glide && swap.contentWidth == 20)
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room, contentWidth: 25)
        #expect(swap.contentWidth == 25 && swap.extent == room)
    }

    @Test("Monitor leaves straight for the incoming width")
    func direct() {
        var swap = swap(showing: monitor, width: 35)
        swap.update(music, mode: .compact, reduceMotion: false, contentWidth: 20)
        #expect(swap.handoff == .direct && swap.contentWidth == 20)
    }

    @Test("a pill that hides keeps the outline it had", arguments: [true, false])
    func hides(concealed: Bool) {
        var swap = swap(showing: alert, width: 25, extent: room)
        #expect(swap.leavingExtent == .zero)
        swap.update(concealed ? alert : nil, mode: .hidden, reduceMotion: false,
                    declaredExtent: concealed ? room : .zero, contentWidth: concealed ? 25 : nil)
        #expect(swap.contentWidth == 25 && swap.leavingExtent == room && swap.extent == .zero)
        swap.update(music, mode: .compact, reduceMotion: false, contentWidth: 20)
        #expect(swap.contentWidth == 20 && swap.leavingExtent == .zero && swap.extent == .zero)
    }

    @Test("a pill that hides while it is a dot opens to its own width as it fades")
    func hidesFromDot() throws {
        var swap = swap(showing: music, width: 20)
        let closing = swap.update(other, mode: .compact, reduceMotion: false, contentWidth: 25)
        let ticket = try #require(closing)
        #expect(swap.isOnNotch)
        swap.update(nil, mode: .hidden, reduceMotion: false)
        #expect(!swap.isOnNotch && swap.contentWidth == 20 && swap.leavingExtent == .zero && !swap.appearsInPlace)
        swap.finish(ticket)
        #expect(swap.activity == nil && !swap.isClosing)
    }

    @Test("a card that closes to nothing leaves no compact room behind")
    func hidesFromCard() {
        var swap = swap(showing: alert, width: 25, extent: room)
        swap.update(alert, mode: .expanded, reduceMotion: false, declaredExtent: room, contentWidth: 25)
        swap.update(nil, mode: .hidden, reduceMotion: false)
        #expect(swap.leavingExtent == .zero && swap.contentWidth == 25)
    }

    @Test("only a pill coming back from hidden appears at its size")
    func appearsInPlace() {
        var swap = swap(showing: music, width: 20)
        #expect(swap.appearsInPlace)
        swap.update(music, mode: .compact, reduceMotion: false, contentWidth: 20)
        #expect(swap.appearsInPlace)
        swap.update(music, mode: .expanded, reduceMotion: false, contentWidth: 20)
        #expect(!swap.appearsInPlace)
        swap.update(music, mode: .compact, reduceMotion: false, contentWidth: 20)
        #expect(!swap.appearsInPlace)
    }

    @Test("a pill that comes back while it still fades moves on instead of jumping")
    func returnsWhileFading() {
        var swap = swap(showing: alert, width: 25, extent: room)
        swap.update(nil, mode: .hidden, reduceMotion: false)
        var interrupted = swap
        interrupted.update(music, mode: .compact, reduceMotion: false, contentWidth: 20)
        #expect(!interrupted.appearsInPlace)
        swap.finishFading()
        swap.update(music, mode: .compact, reduceMotion: false, contentWidth: 20)
        #expect(swap.appearsInPlace)
        swap.update(other, mode: .compact, reduceMotion: true, contentWidth: 31)
        #expect(!swap.appearsInPlace)
    }

    @Test("a new activity cannot resize a pill that is fading out")
    func newActivityWhileHidden() {
        var swap = swap(showing: alert, width: 25, extent: room)
        swap.update(alert, mode: .hidden, reduceMotion: false, declaredExtent: room, contentWidth: 25)
        swap.update(music, mode: .hidden, reduceMotion: false, contentWidth: 20)
        #expect(swap.contentWidth == 25 && swap.leavingExtent == room)
    }
}

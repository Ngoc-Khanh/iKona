import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Compact alert glide")
struct IslandWidgetGlideTests {
    private let music = IslandActivity(id: "music", kind: .music, priority: .low, startedAt: .distantPast)
    private let alert = IslandActivity(id: "alert", kind: .battery, priority: .high, startedAt: .distantPast,
                                       alertStyle: .compact)
    private let room = IslandCompactExtent(leading: 54, trailing: 54)

    @Test("an alert goes straight to its width, without closing onto the notch")
    func alertIn() throws {
        var swap = IslandWidgetSwap()
        swap.update(music, mode: .compact, reduceMotion: false)
        let closing = swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room)
        let ticket = try #require(closing)
        #expect(swap.handoff == .glide)
        #expect(swap.activity == music && swap.extent == room)
        swap.finish(ticket)
        #expect(swap.activity == alert && swap.extent == room && swap.arrival == .glide)
    }

    @Test("a leaving alert goes straight back to the next width")
    func alertOut() throws {
        var swap = IslandWidgetSwap()
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room)
        let closing = swap.update(music, mode: .compact, reduceMotion: false)
        _ = try #require(closing)
        #expect(swap.handoff == .glide && swap.activity == alert && swap.extent == .zero)
    }

    @Test("the outline holds its width until the next content's room is known")
    func holdsWidth() throws {
        var swap = IslandWidgetSwap()
        swap.update(music, mode: .compact, reduceMotion: false, declaredExtent: .init(trailing: 20))
        let closing = swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: nil)
        let ticket = try #require(closing)
        swap.finish(ticket)
        #expect(swap.activity == music && swap.extent == .init(trailing: 20))
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room)
        #expect(swap.activity == alert && swap.extent == room)
    }

    @Test("Monitor keeps its direct handoff to an alert")
    func monitor() {
        let monitor = IslandActivity(id: "monitor", kind: .monitor, priority: .low, startedAt: .distantPast)
        var swap = IslandWidgetSwap()
        swap.update(monitor, mode: .compact, reduceMotion: false)
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room)
        #expect(swap.handoff == .direct)
    }

    @Test("the outgoing content is gone while the outline is still moving")
    func fades() {
        #expect(IslandSwapVisibility.opacity(openness: 1, closing: .glide) == 1)
        #expect(IslandSwapVisibility.opacity(openness: 0.4, closing: .glide) == 0)
        // The next content mounts while the openness is still part way down: it must start from nothing.
        #expect(IslandSwapVisibility.opacity(openness: 0.38, closing: nil, arrival: .glide) == 0)
        #expect(IslandSwapVisibility.opacity(openness: 1, closing: nil, arrival: .glide) == 1)
    }

    @Test("a glide that turns back keeps fading the content it kept")
    func turnsBack() {
        var swap = IslandWidgetSwap()
        swap.update(music, mode: .compact, reduceMotion: false)
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room)
        swap.update(music, mode: .compact, reduceMotion: false)
        #expect(swap.activity == music && !swap.isClosing && swap.arrival == .glide)
    }

    @Test("a glide that changes target before the reveal stays a glide")
    func retargets() {
        let demo = IslandActivity(id: "demo", kind: .demo, priority: .low, startedAt: .distantPast)
        var swap = IslandWidgetSwap()
        swap.update(music, mode: .compact, reduceMotion: false)
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: room)
        swap.update(demo, mode: .compact, reduceMotion: false)
        #expect(swap.handoff == .glide)
    }
}

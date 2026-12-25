import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Compact widget handoff")
struct IslandWidgetSwapTests {
    private func activity(_ kind: IslandActivityKind, id: String) -> IslandActivity {
        IslandActivity(id: id, kind: kind, priority: .normal, startedAt: .distantPast)
    }

    @Test("both directions keep the outgoing widget until the notch closes",
          arguments: [IslandActivityKind("other-widget"), IslandActivityKind("test-notice")], [true, false])
    func handoff(kind: IslandActivityKind, reverse: Bool) throws {
        let other = activity(kind, id: "other"), music = activity(.music, id: "music")
        let (first, next) = reverse ? (music, other) : (other, music)
        var swap = IslandWidgetSwap()
        swap.update(first, mode: .compact, reduceMotion: false)
        let closing = swap.update(next, mode: .compact, reduceMotion: false)
        let ticket = try #require(closing)
        #expect(swap.isClosing && swap.activity == first)
        swap.finish(ticket)
        #expect(!swap.isClosing && swap.activity == next)
    }

    @Test("the incoming compact extent replaces the outgoing room in the reopening update")
    func reopensWithIncomingExtent() throws {
        let music = activity(.music, id: "music")
        let notice = activity("test-notice", id: "notice")
        var swap = IslandWidgetSwap()
        swap.update(music, mode: .compact, reduceMotion: false)
        swap.setPreferredExtent(.init(trailing: 32), for: music.id)
        #expect(swap.extent == .init(trailing: 32))

        let closing = swap.update(notice, mode: .compact, reduceMotion: false, declaredExtent: .init(bottom: 20))
        let ticket = try #require(closing)
        #expect(swap.activity == music && swap.extent == .zero)
        swap.finish(ticket)
        #expect(swap.activity == notice && swap.extent == .init(bottom: 20))

        swap.setPreferredExtent(.init(trailing: 32), for: music.id)
        #expect(swap.extent == .init(bottom: 20))
        let returnClosing = swap.update(music, mode: .compact, reduceMotion: false)
        let returnTicket = try #require(returnClosing)
        swap.finish(returnTicket)
        #expect(swap.activity == music && swap.extent == .zero)
    }

    @Test("a completed close waits for the latest incoming card's declared extent")
    func waitsForLatestExtent() throws {
        let music = activity(.music, id: "music")
        let connected = activity("test-notice", id: "connected")
        let disconnected = activity("test-notice", id: "disconnected")
        var swap = IslandWidgetSwap()
        swap.update(music, mode: .compact, reduceMotion: false)
        let closing = swap.update(connected, mode: .compact, reduceMotion: false, declaredExtent: .init(bottom: 20))
        let ticket = try #require(closing)
        let replacement = swap.update(disconnected, mode: .compact, reduceMotion: false, declaredExtent: nil)
        #expect(replacement == nil)
        swap.finish(ticket)
        #expect(swap.isClosing && swap.activity == music && swap.extent == .zero)

        swap.update(disconnected, mode: .compact, reduceMotion: false, declaredExtent: .init(bottom: 27))
        #expect(!swap.isClosing && swap.activity == disconnected && swap.extent == .init(bottom: 27))
    }

    @Test("the pinch leaves the camera housing or a visible floating dot")
    func closedWidth() {
        let floating = IslandLayout(compactSize: .init(width: 200, height: 32),
                                    expandedSize: .init(width: 345, height: 175), notchWidth: 0)
        let notched = IslandLayout(compactSize: .init(width: 296, height: 38),
                                   expandedSize: .init(width: 380, height: 180), notchWidth: 220)
        #expect(IslandWidgetSwap.closedWidth(for: floating) == floating.compactSize.height)
        #expect(IslandWidgetSwap.closedWidth(for: notched) == notched.notchWidth)
    }

    @Test("a cancelled close cannot reveal an obsolete widget")
    func interrupted() throws {
        var swap = IslandWidgetSwap()
        let other = activity("other-widget", id: "other")
        swap.update(other, mode: .compact, reduceMotion: false)
        let closing = swap.update(activity(.music, id: "music"), mode: .compact, reduceMotion: false)
        let ticket = try #require(closing)
        swap.update(other, mode: .compact, reduceMotion: false)
        swap.finish(ticket)
        #expect(swap.activity == other && !swap.isClosing)
    }

    @Test("expanding during a pinch shows the incoming widget at once; the late finish is ignored")
    func expandDuringPinch() throws {
        var swap = IslandWidgetSwap()
        let music = activity(.music, id: "music")
        let notice = activity("test-notice", id: "notice")
        swap.update(music, mode: .compact, reduceMotion: false)
        let closing = swap.update(notice, mode: .compact, reduceMotion: false)
        let ticket = try #require(closing)
        #expect(swap.activity == music && swap.isClosing)

        swap.update(notice, mode: .expanded, reduceMotion: false)
        #expect(swap.activity == notice && !swap.isClosing)
        swap.finish(ticket)
        #expect(swap.activity == notice && !swap.isClosing)
    }

    @Test("same widget updates, Reduce Motion and expanded changes bypass the pinch")
    func directUpdates() {
        var swap = IslandWidgetSwap()
        for (value, mode, reduced) in [
            (activity(.music, id: "a"), IslandMode.compact, false),
            (activity(.music, id: "b"), .compact, false),
            (activity("other-widget", id: "c"), .compact, true),
            (activity(.music, id: "d"), .expanded, false),
        ] {
            let closing = swap.update(value, mode: mode, reduceMotion: reduced)
            #expect(closing == nil)
            #expect(swap.activity == value && !swap.isClosing)
        }
    }

    @Test("a compact alert takes clicks across the room it asked for")
    func alertTakesClicks() {
        let alert = IslandActivity(id: "alert", kind: .battery, priority: .high, startedAt: .distantPast,
                                   alertStyle: .compact)
        var swap = IslandWidgetSwap()
        swap.update(alert, mode: .compact, reduceMotion: false, declaredExtent: .init(leading: 54, trailing: 54))
        #expect(swap.interactiveCompactWidth(mode: .compact, requested: alert, baseWidth: 296) == 404)

        let music = activity(.music, id: "music")
        var other = IslandWidgetSwap()
        other.update(music, mode: .compact, reduceMotion: false, declaredExtent: .init(leading: 54, trailing: 54))
        #expect(other.interactiveCompactWidth(mode: .compact, requested: music, baseWidth: 296) == nil)
    }
}

import CoreGraphics
@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("Calendar drift")
struct CalendarDriftTransitionTests {
    private func offset(_ phase: Double, _ axis: Axis, direction: Int) -> CGSize {
        CalendarDriftTransition.offset(phase: phase, distance: 12, axis: axis, direction: direction)
    }

    @Test("a later month comes from the right and pushes the old one left; an earlier month the other way")
    func month() {
        #expect(offset(-1, .horizontal, direction: 1) == CGSize(width: 12, height: 0))
        #expect(offset(1, .horizontal, direction: 1) == CGSize(width: -12, height: 0))
        #expect(offset(-1, .horizontal, direction: -1) == CGSize(width: -12, height: 0))
        #expect(offset(1, .horizontal, direction: -1) == CGSize(width: 12, height: 0))
        #expect(offset(0, .horizontal, direction: 1) == .zero)
    }

    @Test("a notice comes from below and leaves upward, whichever way the month went", arguments: [1, -1])
    func notice(direction: Int) {
        #expect(offset(-1, .vertical, direction: direction) == CGSize(width: 0, height: 12))
        #expect(offset(1, .vertical, direction: direction) == CGSize(width: 0, height: -12))
    }

    @Test("the day comes in ahead of its event")
    func order() {
        #expect(IslandDrift.calendarDayTitle.entering.delay < IslandDrift.calendarCard.entering.delay)
    }

    @Test("the card leaves in place, for the words that follow it")
    func card() {
        #expect(IslandDrift.calendarCard.leaving.distance == 0)
    }

    @Test("Reduce Motion fades every side alike, without a delay")
    func reduceMotion() {
        for drift in [IslandDrift.page, .calendarMonth, .calendarDayTitle, .calendarCard, .calendarNoEvents, .calendarDateFold] {
            #expect(drift.entering.animation(reduceMotion: true) == .easeInOut(duration: 0.2))
            #expect(drift.leaving.animation(reduceMotion: true) == .easeInOut(duration: 0.2))
        }
    }

    @Test("Reduce Motion gives the card its size and its minutes at once")
    func reducedCard() {
        #expect(IslandAnimation.calendarCardSize(reduceMotion: true) == nil)
        #expect(IslandAnimation.calendarMinutes(reduceMotion: true) == nil)
    }

    @Test("the card grows from its bottom edge, which never moves")
    func cardShape() {
        let room = CGRect(x: 0, y: 0, width: 184, height: CalendarEventList.maximumHeight)
        for height in [CalendarEventCard.height, 70, CalendarEventList.maximumHeight] {
            let card = CalendarCardShape(height: height).path(in: room).boundingRect
            #expect(card.maxY == room.maxY && abs(card.height - height) < 0.01)
        }
    }

    @Test("the list grows with its events until it would reach the date, then scrolls")
    func listHeight() {
        #expect([2, 4, 5, 9].map(CalendarEventList.height(count:)) == [54, 98, 106, 106])
    }
}

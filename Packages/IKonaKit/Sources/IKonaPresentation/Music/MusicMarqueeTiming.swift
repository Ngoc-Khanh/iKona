import CoreGraphics
import Foundation
import SwiftUI

/// When a group of marquees moves: they rest together, each glides its own distance, and the group starts
/// over once the longest has gone its whole way, so a title and an artist scroll in step.
nonisolated struct MusicMarqueeTiming: Equatable {
    static let speed: CGFloat = 30
    static let rest: TimeInterval = 1.25

    var startDate: Date
    /// The longest distance in the group: one text width plus the gap to its copy. Zero when all fit.
    var longestDistance: CGFloat

    /// One rest plus the longest glide.
    var cycle: TimeInterval {
        Self.rest + Double(longestDistance / Self.speed)
    }

    /// When a text that must glide `reveal` to bring its end into view has shown all of itself: after the
    /// rest and that glide. `startDate` when nothing moves.
    func revealDate(of reveal: CGFloat) -> Date {
        guard longestDistance > 0, reveal > 0 else { return startDate }
        return startDate.addingTimeInterval(Self.rest + Double(reveal / Self.speed))
    }

    /// Where a text that glides `distance` is at `date`, as `glide(distance:)` plays it.
    func offset(distance: CGFloat, at date: Date) -> CGFloat {
        guard longestDistance > 0 else { return 0 }
        let time = max(0, date.timeIntervalSince(startDate)).truncatingRemainder(dividingBy: cycle)
        return -min(distance, max(0, CGFloat(time - Self.rest) * Self.speed))
    }

    /// The loop of a text that glides `distance` before its copy takes its place: it rests at the start,
    /// glides at a constant speed, then waits at its copy until the longest text of the group has gone its
    /// whole way. `nil` when nothing moves.
    func glide(distance: CGFloat) -> ScrollingStrip.Glide? {
        guard longestDistance > 0, distance > 0 else { return nil }
        let cycle = cycle
        let arrival = min(Self.rest + Double(distance / Self.speed), cycle)
        return ScrollingStrip.Glide(
            startDate: startDate,
            lap: .seconds(cycle),
            keyTimes: [0, Self.rest / cycle, arrival / cycle, 1],
            offsets: [0, 0, -distance, -distance]
        )
    }
}

/// Remembers how far a line had scrolled when it left the screen, so the same line goes on from there when
/// it comes back. Another line starts from the beginning.
nonisolated struct MusicMarqueeMemory: Equatable {
    private var shownText: String?
    private var leftText: String?
    private var elapsed: TimeInterval = 0

    /// Call when the line on screen changes, `nil` when none is. Sets `clock`, the date the scroll of
    /// `text` counts from.
    mutating func show(_ text: String?, clock: inout Date, at now: Date) {
        if let shownText {
            leftText = shownText
            elapsed = now.timeIntervalSince(clock)
        }
        if let text {
            clock = text == leftText ? now.addingTimeInterval(-elapsed) : now
        }
        shownText = text
    }
}

/// The longest glide among the marquees inside a view, so their parent can time them together.
struct MusicMarqueeDistanceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

/// The longest glide that brings the end of a marquee's text out of its faded edge, so the owner knows when
/// every line has been read in full.
struct MusicMarqueeRevealKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

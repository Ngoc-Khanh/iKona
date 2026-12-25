import SwiftUI

/// One frame of a droplet badge popping out of the compact island's outer edge, relative to the midpoint of
/// that edge, for a compact adornment. The badge stays on the centre line.
public struct IslandDroplet: Equatable {
    public static let hidden = Self(center: -16, radius: 9, symbolOpacity: 0, maskOpacity: 0)
    public static let detached = Self(center: 20, radius: 13.5, symbolOpacity: 1)

    var center: CGFloat
    var radius: CGFloat
    var symbolOpacity: Double
    var maskOpacity: Double = 1
    /// Height of the bar that holds the badge to the edge, in mask points; the filter rounds it into a waist.
    var neck: CGFloat = 0

    /// Draws the badge larger than its model radius, so the settled circle is about 36 pt.
    static let maskScale: CGFloat = 1.38
    /// Where the detached droplet rests past the island's edge, and how big it is drawn.
    static var restingCenterOffset: CGFloat { detached.center * maskScale }
    static var restingRadius: CGFloat { detached.radius * maskScale }

    // Entry (0.54 s): pushes out behind the body, pops past its resting place on a sticky thread that snaps,
    // then springs back apart.
    private static let push = seconds(70)
    private static let pop = seconds(120)
    private static let crest = seconds(60)
    private static let springBack = seconds(290)
    private static let symbolDelay = seconds(110)
    private static let symbolRise = seconds(140)
    // Exit (0.46 s): gathers in place, sticks back to the side with a neck, then slides straight in.
    private static let gather = seconds(150)
    private static let reach = seconds(130)
    private static let slide = seconds(120)
    private static let symbolFade = seconds(60)
    /// The end of the exit, spent behind the body.
    static let maskFade = seconds(60)

    private static let pushCenter: CGFloat = -4
    private static let popCenter: CGFloat = 21
    private static let crestCenter: CGFloat = 24.5
    private static let bulgeRadius: CGFloat = 16
    // Sticky bar heights: a thick lump, a thread at the crest, and a thick neck when it sticks back on.
    private static let lumpNeck: CGFloat = 22
    static let threadNeck: CGFloat = 6
    private static let rejoinedNeck: CGFloat = 20
    private static let threadSnap = seconds(60)
    private static let gathered = Self(center: 18.8, radius: 12.4, symbolOpacity: 0.65)
    private static let reached = Self(center: 14, radius: 13.2, symbolOpacity: 0.65)
    private static let absorbed = Self(center: -14, radius: 6, symbolOpacity: 0)

    @KeyframesBuilder<Self>
    static func keyframes(from current: Self, showing: Bool, pace: Double = 1) -> some Keyframes<Self> {
        // An interrupted motion starts from wherever the badge is and never turns back on itself.
        // `pace` stretches every segment alike, so a slower droplet keeps the same shape.
        let entry = [current.center, max(current.center, pushCenter), max(current.center, popCenter),
                     max(current.center, crestCenter)]
        let pushSpeed = joinSpeed(3 * (entry[1] - entry[0]) / push, 1.45 * (entry[2] - entry[1]) / pop) / pace
        let popSpeed = joinSpeed((entry[2] - entry[1]) / pop, 1.55 * (entry[3] - entry[2]) / crest) / pace
        let exit = [current.center, min(current.center, gathered.center), min(current.center, reached.center),
                    min(current.center, absorbed.center)]
        let gatherSpeed = joinSpeed((exit[1] - exit[0]) / gather, (exit[2] - exit[1]) / reach) / pace
        let reachSpeed = joinSpeed(1.6 * (exit[2] - exit[1]) / reach, (exit[3] - exit[2]) / slide) / pace
        KeyframeTrack(\.center) {
            if showing {
                CubicKeyframe(entry[1], duration: push * pace, startVelocity: 0, endVelocity: pushSpeed)
                CubicKeyframe(entry[2], duration: pop * pace, startVelocity: pushSpeed, endVelocity: popSpeed)
                CubicKeyframe(entry[3], duration: crest * pace, startVelocity: popSpeed, endVelocity: 0)
                CubicKeyframe(detached.center, duration: springBack * pace, startVelocity: 0, endVelocity: 0)
            } else {
                CubicKeyframe(exit[1], duration: gather * pace, startVelocity: 0, endVelocity: gatherSpeed)
                CubicKeyframe(exit[2], duration: reach * pace, startVelocity: gatherSpeed, endVelocity: reachSpeed)
                CubicKeyframe(exit[3], duration: slide * pace, startVelocity: reachSpeed, endVelocity: 0)
            }
        }
        KeyframeTrack(\.radius) {
            if showing {
                // The lump is widest while the neck is thick, then pinches to the badge as the neck snaps.
                LinearKeyframe(max(current.radius, 11.5), duration: push * pace)
                LinearKeyframe(max(current.radius, bulgeRadius), duration: pop * pace, timingCurve: .easeOut)
                LinearKeyframe(detached.radius, duration: crest * pace, timingCurve: .easeInOut)
            } else {
                // A small breath in before rejoining, then it only shrinks as it slides in.
                LinearKeyframe(min(current.radius, gathered.radius), duration: gather * pace, timingCurve: .easeInOut)
                LinearKeyframe(min(current.radius, reached.radius), duration: reach * pace, timingCurve: .easeInOut)
                LinearKeyframe(min(current.radius, absorbed.radius), duration: slide * pace, timingCurve: .easeIn)
            }
        }
        KeyframeTrack(\.neck) {
            if showing {
                // Thins as the badge pops out, stretches to a thread at the crest, then snaps so it rests apart.
                LinearKeyframe(lumpNeck, duration: push * pace, timingCurve: .easeOut)
                LinearKeyframe(10, duration: pop * pace, timingCurve: .easeIn)
                LinearKeyframe(threadNeck, duration: crest * pace, timingCurve: .easeOut)
                LinearKeyframe(0, duration: threadSnap * pace, timingCurve: .easeIn)
            } else {
                // Stays apart while gathering, then a neck reaches out and sticks it back to the side.
                LinearKeyframe(min(current.neck, threadNeck), duration: gather * pace, timingCurve: .easeIn)
                LinearKeyframe(rejoinedNeck, duration: reach * pace, timingCurve: .easeIn)
            }
        }
        KeyframeTrack(\.maskOpacity) {
            if showing {
                LinearKeyframe(1, duration: push * pace, timingCurve: .easeOut)
            } else {
                // Only the part already behind the body fades, so nothing visibly dissolves.
                LinearKeyframe(current.maskOpacity, duration: (gather + reach + slide) * pace)
                LinearKeyframe(0, duration: maskFade * pace)
            }
        }
        KeyframeTrack(\.symbolOpacity) {
            if showing {
                LinearKeyframe(current.symbolOpacity, duration: symbolDelay * pace)
                LinearKeyframe(1, duration: symbolRise * pace, timingCurve: .easeOut)
            } else {
                LinearKeyframe(min(current.symbolOpacity, gathered.symbolOpacity), duration: (gather + reach) * pace,
                               timingCurve: .easeInOut)
                LinearKeyframe(0, duration: symbolFade * pace, timingCurve: .easeIn)
            }
        }
    }

    private static func seconds(_ milliseconds: Int64) -> TimeInterval {
        Duration.milliseconds(milliseconds) / .seconds(1)
    }

    /// The slower of two neighbouring segment speeds, or zero when the motion turns there.
    private static func joinSpeed(_ incoming: CGFloat, _ outgoing: CGFloat) -> CGFloat {
        guard incoming * outgoing > 0 else { return 0 }
        return abs(incoming) < abs(outgoing) ? incoming : outgoing
    }
}

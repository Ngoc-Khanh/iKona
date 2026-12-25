import SwiftUI

/// One piece of content taking another's place: the new one drifts in out of a blur, a moment after the old one
/// starts to drift out. Nothing here bounces; only the outline does.
struct IslandDrift: Equatable {
    struct Side: Equatable {
        let distance: CGFloat
        let blurRadius: CGFloat
        let duration: Double
        var delay = 0.0

        /// Reduce Motion fades in place, both sides at once.
        func animation(reduceMotion: Bool) -> Animation {
            reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: duration, bounce: 0).delay(delay)
        }
    }

    let entering: Side
    let leaving: Side

    /// The open island's content, switched by a pull or a press of the wheel.
    static let page = IslandDrift(entering: Side(distance: 12, blurRadius: 8, duration: 0.3, delay: 0.06),
                                  leaving: Side(distance: 12, blurRadius: 5.6, duration: 0.225))
}

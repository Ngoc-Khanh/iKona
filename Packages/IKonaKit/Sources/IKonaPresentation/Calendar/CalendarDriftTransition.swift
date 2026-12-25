import SwiftUI

/// What leaves is gone fast: old and new share a place here, and two sets of numbers over each other are unreadable.
extension IslandDrift {
    /// The month's days and its title.
    static let calendarMonth = IslandDrift(entering: Side(distance: 12, blurRadius: 4, duration: 0.4, delay: 0.05),
                                           leaving: Side(distance: 12, blurRadius: 2, duration: 0.225))
    /// What the event card says; the card itself stays.
    static let calendarCardText = calendarMonth
    /// The day, ahead of its event.
    static let calendarDayTitle = IslandDrift(entering: Side(distance: 24, blurRadius: 8, duration: 0.3, delay: 0.05),
                                              leaving: Side(distance: 24, blurRadius: 4, duration: 0.3))
    /// "No events" in the card's place.
    static let calendarNoEvents = IslandDrift(entering: Side(distance: 18, blurRadius: 4, duration: 0.4, delay: 0.15),
                                              leaving: Side(distance: 18, blurRadius: 2, duration: 0.225))
    /// The card on a day with events after one without; it fades where it is on the way out.
    static let calendarCard = IslandDrift(entering: calendarNoEvents.entering,
                                          leaving: Side(distance: 0, blurRadius: 4, duration: 0.225))
    /// The date folding into the line above it as the day's events open.
    static let calendarDateFold = IslandDrift(entering: Side(distance: 10, blurRadius: 4, duration: 0.3, delay: 0.08),
                                              leaving: Side(distance: 10, blurRadius: 4, duration: 0.225))
}

extension IslandAnimation {
    /// The event card growing into the day's list and back. Reduce Motion changes its size at once.
    static func calendarCardSize(reduceMotion: Bool) -> Animation? { reduceMotion ? nil : .spring(duration: 0.4, bounce: 0) }

    /// The event card taking another event's colour.
    static func calendarCardColor(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.3, bounce: 0)
    }

    /// The minutes counting down. Reduce Motion swaps them at once.
    static func calendarMinutes(reduceMotion: Bool) -> Animation? { reduceMotion ? nil : .spring(duration: 0.3, bounce: 0) }
}

/// A piece of the calendar page taking another's place, sideways with a step to another month or else upward.
/// Reduce Motion gets a plain cross-fade.
struct CalendarDriftTransition: Transition {
    /// Asked as the transition runs: a leaving month goes the way of the step that removed it, not of the one
    /// that brought it.
    let viewModel: CalendarPageViewModel
    let drift: IslandDrift
    let axis: Axis
    let reduceMotion: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        let side = phase == .didDisappear ? drift.leaving : drift.entering
        let offset = reduceMotion ? .zero
            : Self.offset(phase: phase.value, distance: side.distance, axis: axis, direction: viewModel.monthDirection)
        content
            .blur(radius: phase.isIdentity || reduceMotion ? 0 : side.blurRadius)
            .opacity(phase.isIdentity ? 1 : 0)
            .modifier(CalendarDriftOffset(offset: offset))
            .animation(viewModel.isMoving ? side.animation(reduceMotion: reduceMotion) : nil, value: phase)
            .allowsHitTesting(phase.isIdentity)
    }

    /// `phase` is -1 before a piece appears and 1 after it left. A later month comes from the right, anything
    /// that moves upward comes from below.
    static func offset(phase: Double, distance: CGFloat, axis: Axis, direction: Int) -> CGSize {
        switch axis {
        case .horizontal: CGSize(width: -phase * CGFloat(direction) * distance, height: 0)
        case .vertical: CGSize(width: 0, height: -phase * distance)
        }
    }
}

/// Moves what is drawn and not the layout: a button that a click removes would jump to the end of an `.offset`,
/// while its blur and opacity still animate.
nonisolated struct CalendarDriftOffset: GeometryEffect {
    var offset: CGSize

    var animatableData: CGSize.AnimatableData {
        get { offset.animatableData }
        set { offset.animatableData = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: offset.width, y: offset.height))
    }
}

extension CalendarPageViewModel {
    /// Keeps what leaves on screen until it has drifted out; `nil` when the page opens on its content.
    func changeAnimation(_ drift: IslandDrift, reduceMotion: Bool) -> Animation? {
        isMoving ? drift.leaving.animation(reduceMotion: reduceMotion) : nil
    }
}

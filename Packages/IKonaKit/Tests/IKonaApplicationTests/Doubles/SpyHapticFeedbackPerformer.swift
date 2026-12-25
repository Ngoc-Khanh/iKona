import IKonaDomain

/// Counts the haptic taps it is asked to play.
actor SpyHapticFeedbackPerformer: HapticFeedbackPerformer {
    private(set) var performCount = 0

    func perform() {
        performCount += 1
    }
}

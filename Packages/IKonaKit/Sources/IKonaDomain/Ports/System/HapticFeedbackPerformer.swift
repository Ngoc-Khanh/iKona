/// Plays haptic feedback on a Force Touch trackpad. Without one, or with the finger off it, nothing is felt.
public protocol HapticFeedbackPerformer: Sendable {
    /// One light tap, played at once.
    func perform() async
}

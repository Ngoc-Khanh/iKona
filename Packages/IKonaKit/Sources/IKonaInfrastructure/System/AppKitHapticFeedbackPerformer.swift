import AppKit
import IKonaDomain

/// Taps the trackpad through `NSHapticFeedbackManager`, with the generic pattern played at once.
@MainActor
public final class AppKitHapticFeedbackPerformer: HapticFeedbackPerformer {
    public init() {}

    public func perform() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }
}

/// What the Settings sidebar says about a pane's feature without opening it.
public enum SettingsPaneStatus: Sendable, Equatable {
    /// The feature's switch is off.
    case off
    /// The feature is on, but macOS has not given it access it needs.
    case needsAccess

    /// `nil` when there is nothing to say: the feature works, or its preferences are not loaded yet.
    public init?(isLoaded: Bool, isEnabled: Bool, needsAccess: Bool = false) {
        guard isLoaded else { return nil }
        if !isEnabled {
            self = .off
        } else if needsAccess {
            self = .needsAccess
        } else {
            return nil
        }
    }
}

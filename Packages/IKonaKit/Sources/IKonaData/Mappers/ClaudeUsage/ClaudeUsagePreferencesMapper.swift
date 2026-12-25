import IKonaDomain

/// Converts `ClaudeUsagePreferences` to and from the property-list dictionary stored in `UserDefaults`.
struct ClaudeUsagePreferencesMapper {
    private enum Key {
        static let isEnabled = "isEnabled"
        static let isPinned = "isPinned"
    }

    func dictionary(from preferences: ClaudeUsagePreferences) -> [String: Any] {
        [Key.isEnabled: preferences.isEnabled, Key.isPinned: preferences.isPinned]
    }

    /// Missing or unreadable fields fall back to `ClaudeUsagePreferences.default`.
    func preferences(from dictionary: [String: Any]?) -> ClaudeUsagePreferences {
        ClaudeUsagePreferences(
            isEnabled: dictionary?[Key.isEnabled] as? Bool ?? ClaudeUsagePreferences.default.isEnabled,
            isPinned: dictionary?[Key.isPinned] as? Bool ?? ClaudeUsagePreferences.default.isPinned
        )
    }
}

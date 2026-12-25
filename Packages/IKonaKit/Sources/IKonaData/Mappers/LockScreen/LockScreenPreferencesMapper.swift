import Foundation
import IKonaDomain

struct LockScreenPreferencesMapper {
    private enum Key {
        static let enabled = "isEnabled"
        static let playsSounds = "playsSounds"
    }

    func dictionary(from preferences: LockScreenPreferences) -> [String: Any] {
        [Key.enabled: preferences.isEnabled, Key.playsSounds: preferences.playsSounds]
    }

    func preferences(from dictionary: [String: Any]?) -> LockScreenPreferences {
        let fallback = LockScreenPreferences.default
        return LockScreenPreferences(
            isEnabled: dictionary?[Key.enabled] as? Bool ?? fallback.isEnabled,
            playsSounds: dictionary?[Key.playsSounds] as? Bool ?? fallback.playsSounds
        )
    }
}

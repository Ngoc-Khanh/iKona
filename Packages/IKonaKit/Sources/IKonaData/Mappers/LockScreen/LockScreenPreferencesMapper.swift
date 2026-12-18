import Foundation
import IKonaDomain

struct LockScreenPreferencesMapper {
    private enum Key {
        static let enabled = "isEnabled"
    }

    func dictionary(from preferences: LockScreenPreferences) -> [String: Any] {
        [Key.enabled: preferences.isEnabled]
    }

    func preferences(from dictionary: [String: Any]?) -> LockScreenPreferences {
        LockScreenPreferences(isEnabled: dictionary?[Key.enabled] as? Bool ?? LockScreenPreferences.default.isEnabled)
    }
}

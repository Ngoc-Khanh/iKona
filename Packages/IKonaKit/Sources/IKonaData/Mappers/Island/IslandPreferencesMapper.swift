import Foundation
import IKonaDomain

/// Converts `IslandPreferences` to and from the property-list dictionary stored in `UserDefaults`.
struct IslandPreferencesMapper {
    private enum Key {
        static let display = "display"
        static let expandsOnHover = "expandsOnHover"
        static let hoverDelayMilliseconds = "hoverDelayMilliseconds"
        static let playsHapticFeedback = "playsHapticFeedback"
        static let appearance = "appearance"
        static let legacyLiquidGlass = "usesLiquidGlass"
    }

    private enum DisplayValue {
        static let automatic = "automatic"
        static let mainDisplay = "mainDisplay"
    }

    private enum AppearanceValue: String {
        case `default`
        case clear
        case glass

        init(_ appearance: IslandAppearance) {
            self = switch appearance {
            case .default: .default
            case .clear: .clear
            case .glass: .glass
            }
        }

        var appearance: IslandAppearance {
            switch self {
            case .default: .default
            case .clear: .clear
            case .glass: .glass
            }
        }
    }

    func dictionary(from preferences: IslandPreferences) -> [String: Any] {
        [
            Key.display: displayValue(for: preferences.display),
            Key.expandsOnHover: preferences.expandsOnHover,
            Key.hoverDelayMilliseconds: Int((clamped(preferences.hoverDelay) / .milliseconds(1)).rounded()),
            Key.playsHapticFeedback: preferences.playsHapticFeedback,
            Key.appearance: AppearanceValue(preferences.appearance).rawValue,
        ]
    }

    /// Missing or unreadable fields fall back to `IslandPreferences.default`; the delay is clamped to
    /// `IslandPreferences.hoverDelayRange`.
    func preferences(from dictionary: [String: Any]?) -> IslandPreferences {
        let fallback = IslandPreferences.default
        guard let dictionary else { return fallback }
        let display = (dictionary[Key.display] as? String).flatMap(display(fromValue:)) ?? fallback.display
        let expandsOnHover = dictionary[Key.expandsOnHover] as? Bool ?? fallback.expandsOnHover
        let hoverDelay = (dictionary[Key.hoverDelayMilliseconds] as? Int)
            .map { clamped(.milliseconds($0)) } ?? fallback.hoverDelay
        let playsHapticFeedback = dictionary[Key.playsHapticFeedback] as? Bool ?? fallback.playsHapticFeedback
        return IslandPreferences(
            display: display,
            expandsOnHover: expandsOnHover,
            hoverDelay: hoverDelay,
            playsHapticFeedback: playsHapticFeedback,
            appearance: appearance(from: dictionary) ?? fallback.appearance
        )
    }

    private func appearance(from dictionary: [String: Any]) -> IslandAppearance? {
        if let storedAppearance = dictionary[Key.appearance] {
            return (storedAppearance as? String).flatMap(AppearanceValue.init(rawValue:))?.appearance
        }
        return dictionary[Key.legacyLiquidGlass] as? Bool == true ? .clear : nil
    }

    private func displayValue(for display: IslandDisplay) -> String {
        switch display {
        case .automatic: DisplayValue.automatic
        case .mainDisplay: DisplayValue.mainDisplay
        }
    }

    private func display(fromValue value: String) -> IslandDisplay? {
        switch value {
        case DisplayValue.automatic: .automatic
        case DisplayValue.mainDisplay: .mainDisplay
        default: nil
        }
    }

    private func clamped(_ delay: Duration) -> Duration {
        let range = IslandPreferences.hoverDelayRange
        return min(max(delay, range.lowerBound), range.upperBound)
    }
}

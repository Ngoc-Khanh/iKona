import Foundation
import IKonaDomain

/// Converts `IslandPreferences` to and from the property-list dictionary stored in `UserDefaults`.
struct IslandPreferencesMapper {
    private enum Key {
        static let display = "display"
        static let displayID = "displayID"
        static let displayName = "displayName"
        static let expandsOnHover = "expandsOnHover"
        static let hoverDelayMilliseconds = "hoverDelayMilliseconds"
        static let playsHapticFeedback = "playsHapticFeedback"
        static let appearance = "appearance"
        static let legacyLiquidGlass = "usesLiquidGlass"
    }

    private enum DisplayValue {
        static let automatic = "automatic"
        static let mainDisplay = "mainDisplay"
        static let all = "all"
        static let specific = "specific"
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
        displayFields(for: preferences.display).merging([
            Key.expandsOnHover: preferences.expandsOnHover,
            Key.hoverDelayMilliseconds: Int((clamped(preferences.hoverDelay) / .milliseconds(1)).rounded()),
            Key.playsHapticFeedback: preferences.playsHapticFeedback,
            Key.appearance: AppearanceValue(preferences.appearance).rawValue,
        ]) { _, new in new }
    }

    /// Missing or unreadable fields fall back to `IslandPreferences.default`; the delay is clamped to
    /// `IslandPreferences.hoverDelayRange`.
    func preferences(from dictionary: [String: Any]?) -> IslandPreferences {
        let fallback = IslandPreferences.default
        guard let dictionary else { return fallback }
        let display = display(from: dictionary) ?? fallback.display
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

    private func displayFields(for display: IslandDisplay) -> [String: Any] {
        switch display {
        case .automatic: [Key.display: DisplayValue.automatic]
        case .mainDisplay: [Key.display: DisplayValue.mainDisplay]
        case .all: [Key.display: DisplayValue.all]
        case .specific(let display):
            [Key.display: DisplayValue.specific, Key.displayID: display.id, Key.displayName: display.name]
        }
    }

    private func display(from dictionary: [String: Any]) -> IslandDisplay? {
        switch dictionary[Key.display] as? String {
        case DisplayValue.automatic: .automatic
        case DisplayValue.mainDisplay: .mainDisplay
        case DisplayValue.all: .all
        case DisplayValue.specific:
            (dictionary[Key.displayID] as? String).map {
                .specific(ConnectedDisplay(id: $0, name: dictionary[Key.displayName] as? String ?? ""))
            }
        default: nil
        }
    }

    private func clamped(_ delay: Duration) -> Duration {
        let range = IslandPreferences.hoverDelayRange
        return min(max(delay, range.lowerBound), range.upperBound)
    }
}

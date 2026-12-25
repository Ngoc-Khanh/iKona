import Foundation
import IKonaDomain

/// Converts `MusicPreferences` to and from the property-list dictionary stored in `UserDefaults`.
struct MusicPreferencesMapper {
    private enum Key {
        static let accessory = "accessory"
        static let quickPeekEnabled = "quickPeekEnabled"
        static let quickPeekOnTrackChange = "quickPeekOnTrackChange"
        static let quickPeekDurationSeconds = "quickPeekDurationSeconds"
        static let showsMediaKeys = "showsMediaKeys"
        static let mediaKeyStyle = "mediaKeyStyle"
        static let followsAudio = "waveformFollowsAudio"
    }

    private enum AccessoryValue {
        static let none = "none"
        static let shuffle = "shuffle"
        static let `repeat` = "repeat"
    }

    private enum MediaKeyStyleValue {
        static let classic = "classic"
        static let droplet = "droplet"
    }

    func dictionary(from preferences: MusicPreferences) -> [String: Any] {
        let quickPeek = preferences.quickPeek
        return [
            Key.accessory: accessoryValue(for: preferences.accessory),
            Key.quickPeekEnabled: quickPeek.isEnabled,
            Key.quickPeekOnTrackChange: quickPeek.showsOnTrackChange,
            Key.quickPeekDurationSeconds: Int(clamped(quickPeek.duration).components.seconds),
            Key.showsMediaKeys: preferences.showsMediaKeys,
            Key.mediaKeyStyle: mediaKeyStyleValue(for: preferences.mediaKeyStyle),
            Key.followsAudio: preferences.followsAudio,
        ]
    }

    /// Missing or unreadable fields fall back to `MusicPreferences.default`; the peek duration is clamped
    /// to `MusicQuickPeek.durationRange`.
    func preferences(from dictionary: [String: Any]?) -> MusicPreferences {
        let fallback = MusicPreferences.default
        let accessory = (dictionary?[Key.accessory] as? String).flatMap(accessory(fromValue:)) ?? fallback.accessory
        let quickPeek = MusicQuickPeek(
            isEnabled: dictionary?[Key.quickPeekEnabled] as? Bool ?? fallback.quickPeek.isEnabled,
            showsOnTrackChange: dictionary?[Key.quickPeekOnTrackChange] as? Bool
                ?? fallback.quickPeek.showsOnTrackChange,
            duration: (dictionary?[Key.quickPeekDurationSeconds] as? Int)
                .map { clamped(.seconds($0)) } ?? fallback.quickPeek.duration
        )
        return MusicPreferences(
            accessory: accessory,
            quickPeek: quickPeek,
            showsMediaKeys: dictionary?[Key.showsMediaKeys] as? Bool ?? fallback.showsMediaKeys,
            mediaKeyStyle: (dictionary?[Key.mediaKeyStyle] as? String)
                .flatMap(mediaKeyStyle(fromValue:)) ?? fallback.mediaKeyStyle,
            followsAudio: dictionary?[Key.followsAudio] as? Bool ?? fallback.followsAudio
        )
    }

    private func accessoryValue(for accessory: MusicAccessory) -> String {
        switch accessory {
        case .none: AccessoryValue.none
        case .shuffle: AccessoryValue.shuffle
        case .repeat: AccessoryValue.repeat
        }
    }

    private func accessory(fromValue value: String) -> MusicAccessory? {
        switch value {
        case AccessoryValue.none: MusicAccessory.none
        case AccessoryValue.shuffle: .shuffle
        case AccessoryValue.repeat: .repeat
        default: nil
        }
    }

    private func mediaKeyStyleValue(for style: MusicMediaKeyStyle) -> String {
        switch style {
        case .classic: MediaKeyStyleValue.classic
        case .droplet: MediaKeyStyleValue.droplet
        }
    }

    private func mediaKeyStyle(fromValue value: String) -> MusicMediaKeyStyle? {
        switch value {
        case MediaKeyStyleValue.classic: .classic
        case MediaKeyStyleValue.droplet: .droplet
        default: nil
        }
    }

    private func clamped(_ duration: Duration) -> Duration {
        let range = MusicQuickPeek.durationRange
        return min(max(duration, range.lowerBound), range.upperBound)
    }
}

import Foundation
import IKonaDomain

/// A player that reports neither shuffle nor repeat to MediaRemote, so iKona reads and sets them with
/// Apple Events through its scripting dictionary. Pure, unit-tested.
nonisolated enum ScriptablePlayer: Sendable, Hashable {
    case music
    case spotify

    init?(bundleID: String?) {
        switch bundleID {
        case "com.apple.Music": self = .music
        case "com.spotify.client": self = .spotify
        default: return nil
        }
    }

    var bundleID: String {
        switch self {
        case .music: "com.apple.Music"
        case .spotify: "com.spotify.client"
        }
    }

    /// Music's `shuffle enabled`, Spotify's `shuffling`; both booleans.
    var shuffleProperty: FourCharCode {
        switch self {
        case .music: fourCharCode("pShE")
        case .spotify: fourCharCode("pShu")
        }
    }

    /// Music's `song repeat` (off, one, all), Spotify's `repeating` (a boolean).
    var repeatProperty: FourCharCode {
        switch self {
        case .music: fourCharCode("pRpt")
        case .spotify: fourCharCode("pRep")
        }
    }

    /// Spotify's dictionary has no way to read or set repeating a single track; `SpotifyCommandLine` sets
    /// it, and `AppleEventsNowPlayingSource` remembers it.
    var reportsRepeatOne: Bool { self == .music }

    /// Posted by the player whenever its playback state changes, including shuffle and repeat.
    var changeNotification: String {
        switch self {
        case .music: "com.apple.Music.playerInfo"
        case .spotify: "com.spotify.client.PlaybackStateChanged"
        }
    }

    func shuffleMode(from descriptor: NSAppleEventDescriptor) -> ShuffleMode? {
        Self.boolean(from: descriptor).map { $0 ? .on : .off }
    }

    func repeatMode(from descriptor: NSAppleEventDescriptor) -> RepeatMode? {
        switch self {
        case .music:
            guard descriptor.descriptorType == fourCharCode("enum") else { return nil }
            return MusicRepeatCode.allCases.first { $0.code == descriptor.enumCodeValue }?.mode
        case .spotify:
            return Self.boolean(from: descriptor).map { $0 ? .all : .off }
        }
    }

    func descriptor(for mode: ShuffleMode) -> NSAppleEventDescriptor {
        NSAppleEventDescriptor(boolean: mode == .on)
    }

    /// For Spotify, `one` turns repeat on as `all`: its dictionary cannot repeat a single track.
    func descriptor(for mode: RepeatMode) -> NSAppleEventDescriptor {
        switch self {
        case .music:
            let code = MusicRepeatCode.allCases.first { $0.mode == mode } ?? .off
            return NSAppleEventDescriptor(enumCode: code.code)
        case .spotify:
            return NSAppleEventDescriptor(boolean: mode != .off)
        }
    }

    private static func boolean(from descriptor: NSAppleEventDescriptor) -> Bool? {
        let booleanTypes = ["bool", "true", "fals"].map(fourCharCode)
        return booleanTypes.contains(descriptor.descriptorType) ? descriptor.booleanValue : nil
    }

    /// Music's `eRpt` enumeration.
    private enum MusicRepeatCode: CaseIterable {
        case off, one, all

        var code: FourCharCode {
            switch self {
            case .off: fourCharCode("kRpO")
            case .one: fourCharCode("kRp1")
            case .all: fourCharCode("kAll")
            }
        }

        var mode: RepeatMode {
            switch self {
            case .off: .off
            case .one: .one
            case .all: .all
            }
        }
    }
}

/// A four-character Apple Event code such as `"core"`, read big-endian.
nonisolated func fourCharCode(_ text: String) -> FourCharCode {
    text.utf8.reduce(0) { $0 << 8 | FourCharCode($1) }
}

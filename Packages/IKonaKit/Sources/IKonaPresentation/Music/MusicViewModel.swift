import CoreGraphics
import Foundation
import IKonaApplication
import IKonaDomain
import Observation
import os

/// The now-playing session for the Music island content. One instance is shared by the compact and
/// expanded views. Transport and mode commands update the state at once and are corrected by the next
/// update.
@Observable
public final class MusicViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")

    public private(set) var nowPlaying: NowPlaying? {
        didSet {
            followSong()
            followSongForPeek()
            guard nowPlaying?.artwork?.id != oldValue?.artwork?.id else { return }
            showArtwork(nowPlaying?.artwork)
        }
    }
    @ObservationIgnored private var artworkDecoding: Task<Void, Never>?

    /// The decoded artwork, kept until the next one is decoded; cleared at once when the artwork goes away.
    public private(set) var artworkImage: CGImage?
    /// The artwork `artworkImage` was decoded from, set even when decoding failed; the views cross-fade
    /// on it, so the fade starts when the new picture lands.
    public private(set) var artworkImageID: String?
    /// The artwork's average colour, readable on black; tints the waveform. `nil` without artwork.
    public private(set) var artworkTint: CGColor?
    /// Identifies the song, so the artwork flips only when the song changes: players such as Chrome
    /// fill in the artist, the album and a sharper artwork a moment after a new song. `nil` when
    /// nothing plays.
    public private(set) var songID: String?
    /// The track `songID` stands for, updated as its details arrive.
    private var currentSong: Track?
    /// The button at the start of the transport row, as chosen in Settings.
    public private(set) var accessory = MusicPreferences.default.accessory
    /// When the compact island shows the track below it, as chosen in Settings.
    public private(set) var quickPeek = MusicPreferences.default.quickPeek
    /// The peek a new track shows; the view ends it with `endTrackPeek(id:)` after `quickPeek.duration`.
    /// A newer track replaces it with another id.
    public private(set) var trackPeekID: Int?
    private var isArtworkPeeking = false
    /// The press whose peek waits out of sight until its ear is out; see `revealMediaKeyPeek(_:)`.
    private var heldBackPress: Int?
    private var lastMediaKeyPress = 0
    private var lastTrackPeekID = 0
    /// The song that last played, or the one already loaded before anything played; a song that differs
    /// from it peeks as soon as it plays.
    private var knownSong: Track?

    private let observeNowPlayingUseCase: any ObserveNowPlayingUseCase
    private let sendPlaybackCommandUseCase: any SendPlaybackCommandUseCase
    private let observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase
    private let openNowPlayingAppUseCase: any OpenNowPlayingAppUseCase
    private let now: () -> Date

    public init(
        observeNowPlayingUseCase: any ObserveNowPlayingUseCase,
        sendPlaybackCommandUseCase: any SendPlaybackCommandUseCase,
        observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase,
        openNowPlayingAppUseCase: any OpenNowPlayingAppUseCase,
        now: @escaping () -> Date = { .now }
    ) {
        self.observeNowPlayingUseCase = observeNowPlayingUseCase
        self.sendPlaybackCommandUseCase = sendPlaybackCommandUseCase
        self.observeMusicPreferencesUseCase = observeMusicPreferencesUseCase
        self.openNowPlayingAppUseCase = openNowPlayingAppUseCase
        self.now = now
    }

    /// Follows the session and the music preferences until the calling task is cancelled. Run it from
    /// `.task`.
    public func observe() async {
        async let preferences: Void = observePreferences()
        await observeNowPlaying()
        await preferences
    }

    private func observeNowPlaying() async {
        do {
            for await nowPlaying in try await observeNowPlayingUseCase.execute().nowPlaying {
                self.nowPlaying = nowPlaying
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing now playing failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observePreferences() async {
        do {
            for await preferences in try await observeMusicPreferencesUseCase.execute().preferences {
                accessory = preferences.accessory
                quickPeek = preferences.quickPeek
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing music preferences failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Decodes off the main actor, so a new song's artwork does not hold up the island; an artwork that
    /// is no longer current is dropped.
    private func showArtwork(_ artwork: Artwork?) {
        artworkDecoding?.cancel()
        guard let artwork else {
            (artworkImage, artworkTint, artworkImageID) = (nil, nil, nil)
            return
        }
        artworkDecoding = Task {
            let decoded = await Task.detached(priority: .userInitiated) {
                MusicArtworkDecoder.image(from: artwork.data).map { ($0, MusicArtworkDecoder.tint(of: $0)) }
            }.value
            guard !Task.isCancelled else { return }
            (artworkImage, artworkTint, artworkImageID) = (decoded?.0, decoded?.1, artwork.id)
        }
    }

    // MARK: - Quick peek

    /// Whether the compact island shows the track below it.
    public var isPeeking: Bool {
        isArtworkPeeking || trackPeekID != nil
    }

    /// Whether the peek is on screen, holding the compact island's outer room open.
    public var isPeekShown: Bool {
        isPeeking && peekText != nil && heldBackPress == nil
    }

    /// "Title ∙ Artist", without the artist when the player reports none; `nil` when nothing plays. A
    /// YouTube channel's " - Topic" suffix is dropped from the artist.
    public var peekText: String? {
        guard let track = nowPlaying?.track else { return nil }
        let artist = track.artist?
            .replacingOccurrences(of: " - Topic", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let artist, !artist.isEmpty else { return track.title }
        return "\(track.title) \u{2219} \(artist)"
    }

    /// The pointer is on the compact island's artwork: peek until it leaves, when quick peek is on.
    public func beginArtworkPeek() {
        guard quickPeek.isEnabled, nowPlaying != nil else { return }
        isArtworkPeeking = true
    }

    public func endArtworkPeek() {
        isArtworkPeeking = false
    }

    /// Ends the new track's peek `id`; ignored when a newer track replaced it.
    public func endTrackPeek(id: Int) {
        guard trackPeekID == id else { return }
        trackPeekID = nil
    }

    /// A ⏮/⏭ press while a track plays starts the track peek, out of sight until the view passes the
    /// returned press to `revealMediaKeyPeek(_:)` once the key's ear is out, even when the new song comes
    /// sooner; a peek already on screen stays. The new song replaces the line and restarts the peek's time.
    @discardableResult
    public func peekAtMediaKey() -> Int {
        lastMediaKeyPress += 1
        guard isPlaying, quickPeek.isEnabled, quickPeek.showsOnTrackChange else { return lastMediaKeyPress }
        if !isPeekShown { heldBackPress = lastMediaKeyPress }
        peekAtNewTrack()
        return lastMediaKeyPress
    }

    /// Lets the peek of `press` open below the island; ignored when a newer press holds it back.
    public func revealMediaKeyPeek(_ press: Int) {
        guard heldBackPress == press else { return }
        heldBackPress = nil
    }

    private func followSong() {
        guard let track = nowPlaying?.track else {
            currentSong = nil
            songID = nil
            return
        }
        if !track.isSameSong(as: currentSong) {
            songID = [track.title, track.artist ?? ""].joined(separator: "\u{1F}")
        }
        currentSong = track
    }

    /// A song peeks when it starts playing, not when it merely shows up paused: a track that was
    /// already loaded resumes quietly, and a skip while paused peeks once the new song plays.
    private func followSongForPeek() {
        guard let nowPlaying else { return }
        if nowPlaying.isPlaying {
            if !nowPlaying.track.isSameSong(as: knownSong) { peekAtNewTrack() }
            knownSong = nowPlaying.track
        } else if knownSong == nil {
            knownSong = nowPlaying.track
        }
    }

    private func peekAtNewTrack() {
        guard quickPeek.isEnabled, quickPeek.showsOnTrackChange else { return }
        lastTrackPeekID += 1
        trackPeekID = lastTrackPeekID
    }

    // MARK: - Commands

    public func togglePlayPause() async {
        guard let current = nowPlaying else { return }
        let date = now()
        let isPlaying = !current.isPlaying
        nowPlaying = current.updated(isPlaying: isPlaying, elapsed: current.elapsed(at: date), at: date)
        if await !send(.togglePlayPause), nowPlaying?.track == current.track {
            nowPlaying = current
        }
    }

    public func nextTrack() async {
        await send(.nextTrack)
    }

    public func previousTrack() async {
        await send(.previousTrack)
    }

    /// Seeks to `fraction` (clamped to 0…1) of the track; ignored when the duration is unknown.
    public func seek(toFraction fraction: Double) async {
        guard let current = nowPlaying, let duration = current.track.duration, duration > .zero else { return }
        let position = duration * min(max(fraction, 0), 1)
        nowPlaying = current.updated(isPlaying: current.isPlaying, elapsed: position, at: now())
        await send(.seek(to: position))
    }

    /// Ignored when the player does not report its shuffle mode.
    public func toggleShuffle() async {
        guard let current = nowPlaying, let mode = current.shuffleMode?.toggled else { return }
        nowPlaying = current.updated(shuffleMode: mode)
        if await !send(.setShuffleMode(mode)), nowPlaying?.track == current.track {
            nowPlaying = current
        }
    }

    /// Ignored when the player does not report its repeat mode.
    public func cycleRepeat() async {
        guard let current = nowPlaying, let mode = current.repeatMode?.next(includingOne: current.supportsRepeatOne) else { return }
        nowPlaying = current.updated(repeatMode: mode)
        if await !send(.setRepeatMode(mode)), nowPlaying?.track == current.track {
            nowPlaying = current
        }
    }

    /// Whether the app playing the session is known, so the track text can open it.
    public var canOpenPlayer: Bool {
        nowPlaying?.sourceBundleID != nil
    }

    /// Brings the app playing the session to the front.
    public func openPlayer() async {
        guard let bundleID = nowPlaying?.sourceBundleID else { return }
        do {
            try await openNowPlayingAppUseCase.execute(OpenNowPlayingAppCommand(bundleID: bundleID))
        } catch {
            Self.logger.error("Opening the player failed: \(String(describing: error), privacy: .public)")
        }
    }

    @discardableResult
    private func send(_ command: PlaybackCommand) async -> Bool {
        do {
            try await sendPlaybackCommandUseCase.execute(SendPlaybackCommandCommand(command: command))
            return true
        } catch {
            Self.logger.error("Playback command failed: \(String(describing: error), privacy: .public)")
            return false
        }
    }

    // MARK: - Formatting

    public var title: String? { nowPlaying?.track.title }
    public var artist: String? { nowPlaying?.track.artist }
    public var isPlaying: Bool { nowPlaying?.isPlaying ?? false }
    public var shuffleMode: ShuffleMode? { nowPlaying?.shuffleMode }
    public var repeatMode: RepeatMode? { nowPlaying?.repeatMode }

    /// Whether the chosen accessory is offered and can act on the current player.
    public var isAccessoryAvailable: Bool {
        guard MusicAccessory.offered.contains(accessory) else { return false }
        return switch accessory {
        case .none: false
        case .shuffle: shuffleMode != nil
        case .repeat: repeatMode != nil
        }
    }
}

import AppKit
import CoreServices
import IKonaDomain

/// Reads and sets a player's shuffle and repeat properties with `get`/`set` Apple Events, the same as
/// `tell application "Spotify" to set shuffling to true`, and Spotify's repeat through `SpotifyCommandLine`
/// when it can. Checking permission and sending block, sometimes for minutes, so every such call runs on the
/// player's own `BlockingCallQueue`. Nothing is sent to a player that is not running, so iKona never
/// launches one. Needs `NSAppleEventsUsageDescription` in the app's Info.plist; macOS asks the user once
/// per player.
nonisolated struct AppleEventsPlayerScripting: PlayerModeScripting {
    private static let timeout: Duration = .seconds(2)
    /// `errAEEventWouldRequireUserConsent`.
    private static let consentRequired: OSStatus = -1744

    private let musicCalls = BlockingCallQueue(label: "dev.ngockhanh.iKona.apple-events.music")
    private let spotifyCalls = BlockingCallQueue(label: "dev.ngockhanh.iKona.apple-events.spotify")

    func permission(for player: ScriptablePlayer) async -> AutomationPermission {
        await calls(for: player).run { Self.permission(for: player, askingUser: false) } ?? .denied
    }

    func modes(of player: ScriptablePlayer) async throws -> PlayerModes {
        try await perform(on: player) {
            let shuffle = try Self.send(Self.event(fourCharCode("getd"), property: player.shuffleProperty, of: player), to: player)
            let repeating = try Self.send(Self.event(fourCharCode("getd"), property: player.repeatProperty, of: player), to: player)
            return PlayerModes(shuffleMode: player.shuffleMode(from: shuffle), repeatMode: player.repeatMode(from: repeating))
        }
    }

    @concurrent
    func supportsRepeatOne(_ player: ScriptablePlayer) async -> Bool {
        player.reportsRepeatOne || SpotifyCommandLine.executableURL() != nil
    }

    func setShuffleMode(_ mode: ShuffleMode, of player: ScriptablePlayer) async throws {
        try await perform(on: player) { try Self.set(player.shuffleProperty, to: player.descriptor(for: mode), of: player) }
    }

    /// Spotify's tool first: only it can repeat a single track. Turning repeat off or on also falls back to
    /// Apple Events, which work without Spotify Premium.
    @concurrent
    func setRepeatMode(_ mode: RepeatMode, of player: ScriptablePlayer) async throws {
        if player == .spotify, let tool = SpotifyCommandLine.executableURL() {
            do {
                return try await SpotifyCommandLine.run(tool, arguments: SpotifyCommandLine.arguments(for: mode))
            } catch where mode == .one {
                throw error
            } catch {
                // Falls through to Apple Events.
            }
        }
        try await perform(on: player) { try Self.set(player.repeatProperty, to: player.descriptor(for: mode), of: player) }
    }

    func playerChanges() async -> AsyncStream<ScriptablePlayer> {
        let (stream, continuation) = AsyncStream.makeStream(of: ScriptablePlayer.self)
        let center = DistributedNotificationCenter.default()
        let observers = [ScriptablePlayer.music, .spotify].map { player in
            let observer = PlayerChangeObserver(player: player, continuation: continuation)
            // Delivered even while iKona is not the active app, which it almost never is.
            center.addObserver(
                observer,
                selector: #selector(PlayerChangeObserver.receive),
                name: Notification.Name(player.changeNotification),
                object: nil,
                suspensionBehavior: .deliverImmediately
            )
            return observer
        }
        continuation.onTermination = { _ in
            observers.forEach { DistributedNotificationCenter.default().removeObserver($0) }
        }
        return stream
    }

    private func calls(for player: ScriptablePlayer) -> BlockingCallQueue {
        switch player {
        case .music: musicCalls
        case .spotify: spotifyCalls
        }
    }

    /// Runs `work` on the player's queue. A cancelled caller gets `MusicError.commandFailed`.
    private func perform<Value: Sendable>(
        on player: ScriptablePlayer,
        _ work: @escaping @Sendable () throws -> Value
    ) async throws -> Value {
        guard let result = await calls(for: player).run({ Result(catching: work) }) else {
            throw MusicError.commandFailed
        }
        return try result.get()
    }

    private static func isRunning(_ player: ScriptablePlayer) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: player.bundleID).isEmpty
    }

    private static func permission(for player: ScriptablePlayer, askingUser: Bool) -> AutomationPermission {
        guard isRunning(player) else { return .denied }
        let target = NSAppleEventDescriptor(bundleIdentifier: player.bundleID)
        guard let address = target.aeDesc else { return .denied }
        let wildcard = fourCharCode("****")
        switch AEDeterminePermissionToAutomateTarget(address, wildcard, wildcard, askingUser) {
        case noErr: return .granted
        case consentRequired: return .undetermined
        default: return .denied
        }
    }

    private static func set(
        _ property: FourCharCode,
        to value: NSAppleEventDescriptor,
        of player: ScriptablePlayer
    ) throws {
        guard permission(for: player, askingUser: true) == .granted else { throw MusicError.commandFailed }
        let event = event(fourCharCode("setd"), property: property, of: player)
        event.setParam(value, forKeyword: fourCharCode("data"))
        _ = try send(event, to: player)
    }

    /// A `core` event whose direct object is `property` of the player's application object.
    private static func event(
        _ id: AEEventID,
        property: FourCharCode,
        of player: ScriptablePlayer
    ) -> NSAppleEventDescriptor {
        let event = NSAppleEventDescriptor.appleEvent(
            withEventClass: fourCharCode("core"),
            eventID: id,
            targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: player.bundleID),
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )
        let specifier = NSAppleEventDescriptor.record()
        specifier.setDescriptor(NSAppleEventDescriptor(typeCode: fourCharCode("prop")), forKeyword: fourCharCode("want"))
        specifier.setDescriptor(NSAppleEventDescriptor(enumCode: fourCharCode("prop")), forKeyword: fourCharCode("form"))
        specifier.setDescriptor(NSAppleEventDescriptor(typeCode: property), forKeyword: fourCharCode("seld"))
        specifier.setDescriptor(NSAppleEventDescriptor.null(), forKeyword: fourCharCode("from"))
        if let objectSpecifier = specifier.coerce(toDescriptorType: fourCharCode("obj ")) {
            event.setParam(objectSpecifier, forKeyword: fourCharCode("----"))
        }
        return event
    }

    /// The reply's direct object. A failed send or an error in the reply throws `MusicError.commandFailed`.
    private static func send(_ event: NSAppleEventDescriptor, to player: ScriptablePlayer) throws -> NSAppleEventDescriptor {
        guard isRunning(player) else { throw MusicError.commandFailed }
        let reply: NSAppleEventDescriptor
        do {
            reply = try event.sendEvent(options: [.waitForReply, .neverInteract], timeout: timeout / .seconds(1))
        } catch {
            throw MusicError.commandFailed
        }
        if let error = reply.paramDescriptor(forKeyword: fourCharCode("errn")), error.int32Value != noErr {
            throw MusicError.commandFailed
        }
        return reply.paramDescriptor(forKeyword: fourCharCode("----")) ?? NSAppleEventDescriptor.null()
    }
}

/// Forwards one player's change notification to a stream.
private nonisolated final class PlayerChangeObserver: NSObject, Sendable {
    private let player: ScriptablePlayer
    private let continuation: AsyncStream<ScriptablePlayer>.Continuation

    init(player: ScriptablePlayer, continuation: AsyncStream<ScriptablePlayer>.Continuation) {
        self.player = player
        self.continuation = continuation
    }

    @objc nonisolated func receive(_ notification: Notification) {
        continuation.yield(player)
    }
}

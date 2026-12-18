import Foundation
import IKonaDomain
import os

/// The system's now-playing session, read by the MediaRemote helper (see `MediaRemoteHelperProcess`).
///
/// The helper runs only while at least one `nowPlayingChanges()` stream is subscribed. Each new stream
/// gets the latest session first. If the helper exits while streams remain, it is restarted after 1, 2,
/// 4… seconds, up to 30. Players such as Chrome report no session for up to about 1.3 s between
/// tracks, so a session that disappears is reported as `nil` only after `endedSessionGrace`; a session
/// that comes back sooner replaces it without the gap. Marked `@MainActor` explicitly: conforming to the
/// `Sendable` port would otherwise make it nonisolated despite the target's default isolation.
@MainActor
public final class MediaRemoteNowPlayingSource: NowPlayingSource {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")
    private static let initialRestartDelay: Duration = .seconds(1)
    private static let maximumRestartDelay: Duration = .seconds(30)
    /// More than twice the longest gap measured, so a slow track load does not show "Not Playing".
    static let endedSessionGrace: Duration = .seconds(3)

    private let helperURL: URL?
    private var continuations: [Int: AsyncStream<NowPlaying?>.Continuation] = [:]
    private var nextContinuationID = 0
    private var latest: NowPlaying?
    private var helper: MediaRemoteHelperProcess?
    private var readTask: Task<Void, Never>?
    private var restartTask: Task<Void, Never>?
    private var endedSessionTask: Task<Void, Never>?
    private var restartDelay = initialRestartDelay

    /// - Parameter frameworksURL: where the app embeds `IKonaMediaRemoteHelper`, normally
    ///   `Bundle.main.privateFrameworksURL`.
    public init(frameworksURL: URL?) {
        helperURL = MediaRemoteHelperLocator.helperURL(in: frameworksURL)
    }

    isolated deinit {
        stopHelper()
        continuations.values.forEach { $0.finish() }
    }

    public func nowPlayingChanges() async -> AsyncStream<NowPlaying?> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: NowPlaying?.self,
            bufferingPolicy: .bufferingNewest(1)
        )
        let id = nextContinuationID
        nextContinuationID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.removeContinuation(id) }
        }
        continuation.yield(latest)
        if helper == nil, restartTask == nil { startHelper() }
        return stream
    }

    public func send(_ command: PlaybackCommand) async throws {
        guard let helper else { throw MusicError.sourceUnavailable }
        do {
            try helper.send(MediaRemoteLineDecoder.line(for: command))
        } catch {
            throw MusicError.commandFailed
        }
    }

    private func startHelper() {
        guard let helperURL else {
            Self.logger.error("IKonaMediaRemoteHelper is not embedded in the app")
            return
        }
        do {
            let helper = try MediaRemoteHelperProcess(helperURL: helperURL)
            self.helper = helper
            readTask = Task { [weak self] in
                for await line in helper.lines {
                    self?.receive(line)
                }
                self?.helperExited()
            }
        } catch {
            Self.logger.error("Could not start the MediaRemote helper: \(error.localizedDescription)")
            scheduleRestart()
        }
    }

    private func receive(_ line: MediaRemoteLineDecoder.Line) {
        restartDelay = Self.initialRestartDelay
        switch line {
        case .nowPlaying(let session):
            endedSessionTask?.cancel()
            endedSessionTask = nil
            publish(session)
        case .none:
            guard latest != nil, endedSessionTask == nil else { return }
            endedSessionTask = Task { [weak self] in
                try? await Task.sleep(for: Self.endedSessionGrace)
                guard let self, !Task.isCancelled else { return }
                endedSessionTask = nil
                publish(nil)
            }
        }
    }

    private func publish(_ nowPlaying: NowPlaying?) {
        guard nowPlaying != latest else { return }
        latest = nowPlaying
        continuations.values.forEach { $0.yield(nowPlaying) }
    }

    private func helperExited() {
        helper = nil
        readTask = nil
        guard !continuations.isEmpty else { return }
        Self.logger.warning("The MediaRemote helper exited; restarting in \(self.restartDelay)")
        scheduleRestart()
    }

    private func scheduleRestart() {
        let delay = restartDelay
        restartDelay = min(restartDelay * 2, Self.maximumRestartDelay)
        restartTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard let self, !Task.isCancelled else { return }
            restartTask = nil
            if !continuations.isEmpty { startHelper() }
        }
    }

    private func removeContinuation(_ id: Int) {
        continuations.removeValue(forKey: id)
        if continuations.isEmpty { stopHelper() }
    }

    private func stopHelper() {
        restartTask?.cancel()
        restartTask = nil
        endedSessionTask?.cancel()
        endedSessionTask = nil
        readTask?.cancel()
        readTask = nil
        helper?.stop()
        helper = nil
        latest = nil
    }
}

import Foundation
import IKonaDomain

public struct DefaultObserveAudioLevelsUseCase: ObserveAudioLevelsUseCase {
    /// This much unbroken silence is taken for a tap that hears nothing: a refused permission, or an app
    /// that plays its sound from a process iKona does not know.
    private static let silenceLimit = Duration.seconds(5)

    private let audioLevelSource: any AudioLevelSource
    private let timeProvider: any TimeProvider

    public init(audioLevelSource: any AudioLevelSource, timeProvider: any TimeProvider) {
        self.audioLevelSource = audioLevelSource
        self.timeProvider = timeProvider
    }

    public func execute(_ command: ObserveAudioLevelsCommand) async throws -> ObserveAudioLevelsResult {
        let source = await audioLevelSource.levelChanges(of: command.bundleID)
        let timeProvider = timeProvider
        let (stream, continuation) = AsyncStream.makeStream(of: AudioLevels?.self)
        let forwarding = Task {
            var isLive = false
            var silentSince: Date?
            for await levels in source {
                if let levels {
                    isLive = true
                    silentSince = nil
                    continuation.yield(levels)
                } else if isLive {
                    let now = timeProvider.now
                    let since = silentSince ?? now
                    silentSince = since
                    isLive = .seconds(now.timeIntervalSince(since)) < Self.silenceLimit
                    continuation.yield(isLive ? .silent : nil)
                }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in forwarding.cancel() }
        return ObserveAudioLevelsResult(levels: stream)
    }
}

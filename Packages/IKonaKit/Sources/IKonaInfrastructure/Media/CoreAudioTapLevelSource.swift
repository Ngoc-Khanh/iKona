import IKonaDomain

/// The levels of one app's sound through a Core Audio process tap, 20 times a second. The streams of one app
/// share a tap, which stops when none of them is read.
nonisolated public final class CoreAudioTapLevelSource: AudioLevelSource {
    /// Twenty readings a second: every one redraws the bars, which is most of what following the sound costs.
    private static let frame = Duration.milliseconds(50)

    /// Starting a tap can block while macOS asks for permission.
    private let shared: SharedStreams<String, AudioLevels?>

    public init() {
        let calls = BlockingCallQueue(label: "dev.ngockhanh.iKona.audio-tap")
        shared = SharedStreams { Self.readings(of: $0, calls: calls) }
    }

    public func levelChanges(of bundleID: String) async -> AsyncStream<AudioLevels?> {
        await shared.stream(for: bundleID)
    }

    private static func readings(of bundleID: String, calls: BlockingCallQueue) -> AsyncStream<AudioLevels?> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: AudioLevels?.self, bufferingPolicy: .bufferingNewest(1)
        )
        let frame = frame
        let reading = Task.detached(priority: .userInitiated) {
            defer { continuation.finish() }
            let started = await calls.run { AudioProcessTap(bundleIDs: TappedBundleIDs.of(bundleID)) }
            guard let tap = started ?? nil else { return }
            var analyzer = AudioSpectrumAnalyzer()
            while !Task.isCancelled {
                let levels = tap.takeSamples().flatMap {
                    analyzer.levels(of: $0, sampleRate: tap.sampleRate, elapsed: frame)
                }
                continuation.yield(levels)
                try? await Task.sleep(for: frame)
            }
        }
        continuation.onTermination = { _ in reading.cancel() }
        return stream
    }
}

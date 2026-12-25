import IKonaDomain
import IKonaApplication
@MainActor
enum ClaudeUsageMascotPlayback: Equatable {
    case compactIdle
    case compactHover
    case expanded

    private static let pauseBetweenWaves = 15...60
    private static let pauseBetweenDances = 30...60

    static func play(
        _ mode: Self,
        set: ClaudeUsageMascotSet,
        chooseWaveDelay: (ClosedRange<Int>) -> Int = { Int.random(in: $0) },
        show: ((frames: ClaudeUsageMascotFrames, index: Int)?) -> Void,
        sleep: (Duration) async throws -> Void
    ) async {
        func run(_ frames: ClaudeUsageMascotFrames) async throws {
            for (index, delay) in zip(frames.images.indices, frames.delays) {
                try Task.checkCancellation()
                show((frames, index))
                try await sleep(delay)
            }
        }

        guard !Task.isCancelled else { return }
        show(nil)
        do {
            switch mode {
            case .compactIdle:
                guard let waving = set.waving else { return }
                while true {
                    try await sleep(.seconds(chooseWaveDelay(Self.pauseBetweenWaves)))
                    try await run(waving)
                    try Task.checkCancellation()
                    show(nil)
                }
            case .compactHover:
                guard let typing = set.typing else { return }
                while true { try await run(typing) }
            case .expanded:
                guard let dancing = set.dancing else { return }
                while true {
                    try await run(dancing)
                    try Task.checkCancellation()
                    show(nil)
                    try await sleep(.seconds(Int.random(in: Self.pauseBetweenDances)))
                }
            }
        } catch {
            return
        }
    }
}

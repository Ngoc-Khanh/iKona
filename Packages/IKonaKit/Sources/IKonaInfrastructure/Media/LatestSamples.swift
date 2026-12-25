import os

/// The newest mono samples of a tap: the audio callback appends, the reader takes a copy.
nonisolated final class LatestSamples: Sendable {
    private struct State {
        var samples: [Float]
        var next = 0
        var hasNewSamples = false
    }

    private let state: OSAllocatedUnfairLock<State>

    init(count: Int) {
        state = OSAllocatedUnfairLock(initialState: State(samples: [Float](repeating: 0, count: count)))
    }

    /// `interleaved` holds whole frames of `channels` samples, which are averaged.
    func append(_ interleaved: UnsafeBufferPointer<Float>, channels: Int) {
        guard channels > 0 else { return }
        state.withLockUnchecked { state in
            for frame in 0..<interleaved.count / channels {
                var sum: Float = 0
                for channel in 0..<channels { sum += interleaved[frame * channels + channel] }
                state.samples[state.next] = sum / Float(channels)
                state.next = (state.next + 1) % state.samples.count
                state.hasNewSamples = true
            }
        }
    }

    /// Oldest first; `nil` when nothing arrived since the last call.
    func take() -> [Float]? {
        state.withLock { state in
            guard state.hasNewSamples else { return nil }
            state.hasNewSamples = false
            return Array(state.samples[state.next...] + state.samples[..<state.next])
        }
    }
}

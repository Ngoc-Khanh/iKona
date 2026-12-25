@testable import IKonaInfrastructure
import Testing

@Suite("LatestSamples")
struct LatestSamplesTests {
    private func append(_ values: [Float], to samples: LatestSamples, channels: Int = 1) {
        values.withUnsafeBufferPointer { samples.append($0, channels: channels) }
    }

    @Test("gives the newest samples, oldest first")
    func newest() {
        let samples = LatestSamples(count: 4)
        append([1, 2, 3], to: samples)
        append([4, 5, 6], to: samples)
        #expect(samples.take() == [3, 4, 5, 6])
    }

    @Test("mixes interleaved channels")
    func mixes() {
        let samples = LatestSamples(count: 2)
        append([1, 3, -1, -1], to: samples, channels: 2)
        #expect(samples.take() == [2, -1])
    }

    @Test("gives nothing until something new arrives")
    func freshness() {
        let samples = LatestSamples(count: 2)
        #expect(samples.take() == nil)
        append([1, 1], to: samples)
        #expect(samples.take() != nil)
        #expect(samples.take() == nil)
    }
}

import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("AudioSpectrumAnalyzer")
struct AudioSpectrumAnalyzerTests {
    private static let sampleRate = 48_000.0
    private static let frame = Duration.milliseconds(50)

    private static func tone(_ frequency: Double, amplitude: Float = 0.5) -> [Float] {
        (0..<AudioSpectrumAnalyzer.sampleCount).map {
            amplitude * Float(sin(2 * .pi * frequency * Double($0) / sampleRate))
        }
    }

    /// The levels after `frames` of the same samples, so the smoothing has settled.
    private static func levels(
        _ analyzer: inout AudioSpectrumAnalyzer, of samples: [Float], frames: Int = 10
    ) -> AudioLevels? {
        (0..<frames).map { _ in analyzer.levels(of: samples, sampleRate: sampleRate, elapsed: frame) }.last ?? nil
    }

    @Test("silence has no levels", arguments: [Float(0), 0.000_01])
    func silence(amplitude: Float) {
        var analyzer = AudioSpectrumAnalyzer()
        #expect(Self.levels(&analyzer, of: Self.tone(440, amplitude: amplitude)) == nil)
    }

    @Test("a tone fills its own band", arguments: [(80.0, 0), (300.0, 1), (900.0, 2), (2_500.0, 3), (7_000.0, 4)])
    func bands(frequency: Double, band: Int) throws {
        var analyzer = AudioSpectrumAnalyzer()
        let levels = try #require(Self.levels(&analyzer, of: Self.tone(frequency)))
        #expect(levels.bands.count == AudioLevels.bandCount)
        #expect(levels.bands[band] > 0.9)
        #expect(levels.bands.allSatisfy { (0...1).contains($0) })
    }

    @Test("a bar rises over a few frames rather than at once")
    func rises() throws {
        var analyzer = AudioSpectrumAnalyzer()
        let first = try #require(Self.levels(&analyzer, of: Self.tone(900), frames: 1))
        let second = try #require(Self.levels(&analyzer, of: Self.tone(900), frames: 1))
        #expect(first.bands[2] < second.bands[2])
    }

    @Test("20 dB under the recent peak is a low bar")
    func relativeToPeak() throws {
        var analyzer = AudioSpectrumAnalyzer()
        _ = Self.levels(&analyzer, of: Self.tone(900))
        let quiet = try #require(Self.levels(&analyzer, of: Self.tone(900, amplitude: 0.05)))
        #expect(quiet.bands[2] > 0)
        #expect(quiet.bands[2] < 0.3)
    }

    @Test("a quiet song moves the bars once the old peak has faded")
    func peakFades() throws {
        var analyzer = AudioSpectrumAnalyzer()
        _ = Self.levels(&analyzer, of: Self.tone(900))
        let quiet = try #require(Self.levels(&analyzer, of: Self.tone(900, amplitude: 0.05), frames: 300))
        #expect(quiet.bands[2] > 0.9)
    }

    @Test("too few samples have no levels")
    func tooFew() {
        var analyzer = AudioSpectrumAnalyzer()
        #expect(analyzer.levels(of: [0.5], sampleRate: Self.sampleRate, elapsed: Self.frame) == nil)
    }
}

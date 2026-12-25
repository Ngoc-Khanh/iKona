import Accelerate
import IKonaDomain

/// Turns the newest samples into `AudioLevels`. Each band is measured against the loudest it has lately
/// been, so a quiet song moves the bars too.
nonisolated struct AudioSpectrumAnalyzer {
    static let sampleCount = 2_048

    /// Band edges in hertz, one more than there are bands.
    private static let edges: [Double] = [40, 160, 500, 1_500, 4_000, 12_000]
    /// Below this peak the samples are silence; a refused tap delivers exact zeros.
    private static let silencePeak: Float = 0.000_1
    /// Decibels under the recent peak at which a bar is empty.
    private static let range: Float = 30
    /// The quietest peak a band is measured against, in decibels.
    private static let floor: Float = -55
    /// How fast a peak is forgotten, in decibels per second.
    private static let decay: Float = 3
    private static let rise = 0.75
    private static let fall = 0.41

    private let fft = vDSP.FFT(
        log2n: vDSP_Length(sampleCount.trailingZeroBitCount), radix: .radix2, ofType: DSPSplitComplex.self
    )
    private let window = vDSP.window(
        ofType: Float.self, usingSequence: .hanningNormalized, count: sampleCount, isHalfWindow: false
    )
    private var ceilings = [Float](repeating: floor, count: AudioLevels.bandCount)
    private var shown = [Double](repeating: 0, count: AudioLevels.bandCount)

    /// `nil` when the samples are silent. `elapsed` is the time since the previous call.
    mutating func levels(of samples: [Float], sampleRate: Double, elapsed: Duration) -> AudioLevels? {
        let seconds = Float(elapsed / .seconds(1))
        let isSilent = samples.count != Self.sampleCount || vDSP.maximumMagnitude(samples) < Self.silencePeak
        guard !isSilent, let power = powerSpectrum(of: samples) else {
            shown = [Double](repeating: 0, count: AudioLevels.bandCount)
            return nil
        }
        let binWidth = sampleRate / Double(Self.sampleCount)
        for band in 0..<AudioLevels.bandCount {
            let low = min(max(1, Int(Self.edges[band] / binWidth)), power.count - 1)
            let high = min(power.count - 1, max(low, Int(Self.edges[band + 1] / binWidth) - 1))
            let energy = vDSP.sum(power[low...high]) / Float(Self.sampleCount * Self.sampleCount)
            let decibels = 10 * log10(energy + 1e-12)
            ceilings[band] = max(decibels, ceilings[band] - Self.decay * seconds, Self.floor)
            let linear = min(max((decibels - (ceilings[band] - Self.range)) / Self.range, 0), 1)
            // Squared, so a steady passage does not pin every bar near the top.
            let target = Double(linear * linear)
            shown[band] += (target - shown[band]) * (target > shown[band] ? Self.rise : Self.fall)
        }
        return AudioLevels(bands: shown)
    }

    private func powerSpectrum(of samples: [Float]) -> [Float]? {
        guard let fft else { return nil }
        let windowed = vDSP.multiply(samples, window)
        let half = Self.sampleCount / 2
        var real = [Float](repeating: 0, count: half)
        var imaginary = [Float](repeating: 0, count: half)
        var power = [Float](repeating: 0, count: half)
        real.withUnsafeMutableBufferPointer { realPointer in
            imaginary.withUnsafeMutableBufferPointer { imaginaryPointer in
                guard let realBase = realPointer.baseAddress, let imaginaryBase = imaginaryPointer.baseAddress
                else { return }
                var split = DSPSplitComplex(realp: realBase, imagp: imaginaryBase)
                windowed.withUnsafeBytes { bytes in
                    guard let pairs = bytes.bindMemory(to: DSPComplex.self).baseAddress else { return }
                    vDSP_ctoz(pairs, 2, &split, 1, vDSP_Length(half))
                }
                fft.forward(input: split, output: &split)
                vDSP.squareMagnitudes(split, result: &power)
            }
        }
        return power
    }
}

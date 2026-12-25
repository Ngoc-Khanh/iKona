/// How loud the playing app is in each of a few frequency bands, low to high, each from 0 to 1.
public struct AudioLevels: Sendable, Equatable {
    public static let bandCount = 5
    public static let silent = AudioLevels(bands: Array(repeating: 0, count: bandCount))

    public let bands: [Double]

    public init(bands: [Double]) {
        self.bands = bands
    }
}

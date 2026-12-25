import Foundation

/// How much the island gives to a pull: easily at first, then less and less, like something elastic.
public enum IslandPullStretch {
    public static let maximumHeight = 9.0
    /// The travel over which most of the give is used up.
    private static let softness = 50.0

    public static func height(forTravel travel: Double) -> Double {
        maximumHeight * (1 - exp(-max(0, travel) / softness))
    }
}

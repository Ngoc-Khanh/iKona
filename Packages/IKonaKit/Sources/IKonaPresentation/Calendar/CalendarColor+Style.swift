import IKonaDomain
import SwiftUI

extension CalendarColor {
    /// The lowest relative luminance a text colour may have on the black island: a contrast of about 6 to 1.
    static let legibleLuminance = 0.25
    private static let cardFillShare = 0.26

    var color: Color { Color(.sRGB, red: red, green: green, blue: blue) }

    /// The colour for text: a dark one is mixed with white until it can be read on black.
    var textColor: Color { legible.color }

    /// The event card's fill: dark enough for white text, whatever the colour.
    var cardFill: CalendarColor {
        CalendarColor(red: red * Self.cardFillShare, green: green * Self.cardFillShare, blue: blue * Self.cardFillShare)
    }

    /// The second line on `cardFill`.
    var cardText: CalendarColor { mixedWithWhite(0.4).legible }

    var legible: CalendarColor {
        guard luminance < Self.legibleLuminance else { return self }
        var low = 0.0, high = 1.0
        for _ in 0..<12 {
            let middle = (low + high) / 2
            if mixedWithWhite(middle).luminance < Self.legibleLuminance { low = middle } else { high = middle }
        }
        return mixedWithWhite(high)
    }

    var luminance: Double {
        func linear(_ part: Double) -> Double { part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    private func mixedWithWhite(_ amount: Double) -> CalendarColor {
        CalendarColor(red: red + (1 - red) * amount, green: green + (1 - green) * amount, blue: blue + (1 - blue) * amount)
    }
}

/// The page's own colours.
enum CalendarPalette {
    /// Today, as in the system's calendar.
    static let today = Color(.sRGB, red: 1, green: 0.412, blue: 0.38)
    static let todayFill = Color(.sRGB, red: 1, green: 0.271, blue: 0.227)
    /// The card once it lists events of several colours.
    static let listFill = Color(.sRGB, red: 0.11, green: 0.11, blue: 0.118)
}

/// A calendar's colour in sRGB, each part from 0 to 1.
public struct CalendarColor: Sendable, Equatable, Hashable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

/// One of the user's calendars.
public struct EventCalendar: Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    /// The account it belongs to, such as "iCloud".
    public let account: String
    public let color: CalendarColor

    public init(id: String, title: String, account: String, color: CalendarColor) {
        self.id = id
        self.title = title
        self.account = account
        self.color = color
    }
}

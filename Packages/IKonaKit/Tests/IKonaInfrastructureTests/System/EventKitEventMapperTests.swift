import CoreGraphics
import EventKit
import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("EventKitEventMapper")
struct EventKitEventMapperTests {
    @Test("only full access lets events be read", arguments: [
        (EKAuthorizationStatus.fullAccess, CalendarAccess.granted), (.notDetermined, .notDetermined),
        (.denied, .denied), (.restricted, .denied), (.writeOnly, .denied),
    ])
    func access(status: EKAuthorizationStatus, expected: CalendarAccess) {
        #expect(EventKitEventMapper.access(from: status) == expected)
    }

    @Test("an event that repeats is opened by its date too")
    func itemID() {
        let start = Date(timeIntervalSince1970: 1_798_076_400)
        #expect(EventKitEventMapper.itemID("ABC", start: start, repeats: false) == "ABC")
        #expect(EventKitEventMapper.itemID("ABC", start: start, repeats: true) == "20261224T014000Z/ABC")
    }

    @Test("a place is the first line, and never a link", arguments: [
        ("Room 4\n1 Main Street", "Room 4"), ("  Cafe  ", "Cafe"), ("https://zoom.us/j/1", nil), ("", nil), (nil, nil),
    ] as [(String?, String?)])
    func place(location: String?, expected: String?) {
        #expect(EventKitEventMapper.place(location) == expected)
    }

    @Test("colours are read in sRGB, with grey for a calendar without one")
    func color() {
        #expect(EventKitEventMapper.color(CGColor(srgbRed: 1, green: 0.5, blue: 0, alpha: 1)) == .init(red: 1, green: 0.5, blue: 0))
        let white = EventKitEventMapper.color(CGColor(gray: 1, alpha: 1))
        #expect(abs(white.red - 1) < 0.01 && abs(white.blue - 1) < 0.01)
        #expect(EventKitEventMapper.color(nil) == .init(red: 0.56, green: 0.56, blue: 0.58))
    }
}

import Foundation
import IKonaDomain
import Testing

@Suite("MeetingLinkFinder")
struct MeetingLinkFinderTests {
    @Test("finds a known call in text", arguments: [
        ("Join: https://us02web.zoom.us/j/123?pwd=a.b, thanks", "https://us02web.zoom.us/j/123?pwd=a.b"),
        ("<a href=\"https://meet.google.com/abc-defg-hij\">", "https://meet.google.com/abc-defg-hij"),
        ("(https://teams.microsoft.com/l/meetup-join/x?a=1&amp;b=2)", "https://teams.microsoft.com/l/meetup-join/x?a=1&b=2"),
    ])
    func finds(text: String, link: String) {
        #expect(MeetingLinkFinder.link(in: [text])?.absoluteString == link)
    }

    @Test("ignores other sites, look-alikes and unsafe links", arguments: [
        "https://example.com/zoom.us/j/1", "https://zoom.us.example.com/j/1", "https://notzoom.us/j/1",
        "http://zoom.us/j/1", "https://zoom.us@example.com/j/1", "https://zoom.us/", "no link",
    ])
    func ignores(text: String) {
        #expect(MeetingLinkFinder.link(in: [text]) == nil)
    }

    @Test("takes the first text that has one")
    func order() {
        let link = MeetingLinkFinder.link(in: [nil, "Room 4", "https://meet.google.com/a https://zoom.us/j/1", "https://zoom.us/j/2"])
        #expect(link?.absoluteString == "https://meet.google.com/a")
    }
}

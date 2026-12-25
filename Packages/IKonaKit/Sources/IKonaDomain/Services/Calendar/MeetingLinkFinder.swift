import Foundation

/// Finds the video call in an event's text. Anyone can send an invitation, so only known services over
/// `https` count.
public enum MeetingLinkFinder {
    private static let hosts = [
        "zoom.us", "zoomgov.com", "meet.google.com", "teams.microsoft.com", "teams.live.com", "webex.com",
        "facetime.apple.com", "whereby.com", "meet.jit.si", "chime.aws", "gotomeet.me", "meet.goto.com",
    ]

    /// The first call in `texts`, such as an event's URL, location and notes, in that order.
    public static func link(in texts: [String?]) -> URL? {
        for case let text? in texts {
            for match in text.matches(of: /https:\/\/[^\s<>"'\\]+/.ignoresCase()) {
                let link = match.output.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:!?)]}*_"))
                    .replacing("&amp;", with: "&")
                if let url = URL(string: link), isCall(url) { return url }
            }
        }
        return nil
    }

    private static func isCall(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased(), url.user() == nil, url.path().count > 1 else { return false }
        return hosts.contains { host == $0 || host.hasSuffix(".\($0)") }
    }
}

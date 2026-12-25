@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("MediaRemoteNowPlayingSource")
struct MediaRemoteNowPlayingSourceTests {
    /// Chrome left gaps of 0.4–1.3 s without a session between tracks (measured 2026-12-13); a shorter
    /// grace showed "Not Playing" and flipped the artwork twice.
    @Test("an ended session is held longer than a browser's gap between tracks")
    func endedSessionGraceOutlastsTrackGaps() {
        #expect(MediaRemoteNowPlayingSource.endedSessionGrace >= .seconds(2.5))
    }
}

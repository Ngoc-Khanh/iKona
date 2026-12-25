import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@Suite("MediaKeyEventDecoder")
struct MediaKeyEventDecoderTests {
    /// `data1` of a system-defined media key event: the key in the high half, the state and repeat flag
    /// in the low half (0x0A down, 0x0B up).
    private static func data1(key: Int, state: Int, isRepeat: Bool = false) -> Int {
        key << 16 | state << 8 | (isRepeat ? 1 : 0)
    }

    @Test("a key going down decodes to its media key", arguments: [
        (17, MediaKey.nextTrack), (19, .nextTrack), (18, .previousTrack), (20, .previousTrack),
    ])
    func keyDown(key: Int, expected: MediaKey) {
        #expect(MediaKeyEventDecoder.mediaKey(subtype: 8, data1: Self.data1(key: key, state: 0x0A)) == expected)
    }

    @Test("a key going up or repeating is ignored")
    func upOrRepeat() {
        #expect(MediaKeyEventDecoder.mediaKey(subtype: 8, data1: Self.data1(key: 17, state: 0x0B)) == nil)
        #expect(MediaKeyEventDecoder.mediaKey(subtype: 8, data1: Self.data1(key: 17, state: 0x0A, isRepeat: true)) == nil)
    }

    @Test("other keys and other system events are ignored")
    func otherEvents() {
        // 16 is play/pause, 0 and 1 are the volume keys.
        for key in [16, 0, 1] {
            #expect(MediaKeyEventDecoder.mediaKey(subtype: 8, data1: Self.data1(key: key, state: 0x0A)) == nil)
        }
        #expect(MediaKeyEventDecoder.mediaKey(subtype: 7, data1: Self.data1(key: 17, state: 0x0A)) == nil)
    }
}

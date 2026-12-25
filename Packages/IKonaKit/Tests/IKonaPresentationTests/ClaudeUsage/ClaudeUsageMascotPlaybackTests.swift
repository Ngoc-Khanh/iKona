import IKonaDomain
import CoreGraphics
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("ClaudeUsageMascotPlayback")
struct ClaudeUsageMascotPlaybackTests {
    private enum Event: Equatable {
        case frame(Int?)
        case sleep(Duration)
    }

    @Test("compact chooses a fresh delay between 15 and 60 seconds for each wave")
    func compactIdle() async throws {
        let set = try mascotSet()
        var events: [Event] = []
        var delays = [15, 60].makeIterator()
        await ClaudeUsageMascotPlayback.play(.compactIdle, set: set, chooseWaveDelay: { range in
            #expect(range == 15...60)
            return delays.next() ?? 15
        }) { frame in
            events.append(.frame(frame?.index))
        } sleep: { duration in
            events.append(.sleep(duration))
            if events.count >= 8 { throw CancellationError() }
        }
        #expect(events == [
            .frame(nil), .sleep(.seconds(15)),
            .frame(0), .sleep(.milliseconds(250)), .frame(1), .sleep(.milliseconds(250)),
            .frame(nil), .sleep(.seconds(60)),
        ])
    }

    @Test("interrupting compact idle before the deadline never shows a wave frame")
    func interruptedRest() async throws {
        let set = try mascotSet()
        var events: [Event] = []
        await ClaudeUsageMascotPlayback.play(.compactIdle, set: set, chooseWaveDelay: { _ in 15 }) { frame in
            events.append(.frame(frame?.index))
        } sleep: { duration in
            events.append(.sleep(duration))
            throw CancellationError()
        }
        #expect(events == [.frame(nil), .sleep(.seconds(15))])
    }

    @Test("hover interrupts a wave and starts typing without waiting")
    func hoverDuringWave() async throws {
        let set = try mascotSet()
        var events: [Event] = []
        await ClaudeUsageMascotPlayback.play(.compactIdle, set: set, chooseWaveDelay: { _ in 15 }) { frame in
            events.append(.frame(frame?.index))
        } sleep: { duration in
            events.append(.sleep(duration))
            if duration != .seconds(15) { throw CancellationError() }
        }
        #expect(events == [.frame(nil), .sleep(.seconds(15)), .frame(0), .sleep(.milliseconds(250))])

        events = []
        await ClaudeUsageMascotPlayback.play(.compactHover, set: set) { frame in
            events.append(.frame(frame?.index))
        } sleep: { duration in
            events.append(.sleep(duration))
            throw CancellationError()
        }
        #expect(events == [.frame(nil), .frame(0), .sleep(.milliseconds(400))])
    }

    @Test("expanded starts Dancing without an idle wait")
    func expanded() async throws {
        let set = try mascotSet()
        var events: [Event] = []
        await ClaudeUsageMascotPlayback.play(.expanded, set: set) { frame in
            events.append(.frame(frame?.index))
        } sleep: { duration in
            events.append(.sleep(duration))
            throw CancellationError()
        }
        #expect(events == [.frame(nil), .frame(0), .sleep(.milliseconds(600))])
    }

    @Test("compact stays still when its wave or typing artwork is missing", arguments: [false, true])
    func missingCompactAnimation(hovering: Bool) async throws {
        let complete = try mascotSet()
        let set = ClaudeUsageMascotSet(still: complete.still, dancing: complete.dancing, typing: nil, waving: nil)
        var events: [Event] = []
        await ClaudeUsageMascotPlayback.play(hovering ? .compactHover : .compactIdle, set: set) { frame in
            events.append(.frame(frame?.index))
        } sleep: { duration in
            events.append(.sleep(duration))
            throw CancellationError()
        }
        #expect(events == [.frame(nil)])
    }

    private func mascotSet() throws -> ClaudeUsageMascotSet {
        let stillData = try testImageData(width: 8, height: 4)
        let still = try #require(ClaudeUsageMascotImage.frames(from: stillData))
        func animation(_ delay: Double) throws -> ClaudeUsageMascotFrames {
            let data = try testImageData(width: 8, height: 4, opaque: [
                CGRect(x: 0, y: 0, width: 4, height: 4),
                CGRect(x: 1, y: 0, width: 4, height: 4),
            ], delay: delay)
            return try #require(ClaudeUsageMascotImage.frames(from: data))
        }
        return try ClaudeUsageMascotSet(still: still, dancing: animation(0.6), typing: animation(0.4), waving: animation(0.25))
    }
}

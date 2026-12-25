import SwiftUI
import Testing
@testable import IKonaPresentation

@MainActor
@Suite("MusicMediaKeyEar")
struct MusicMediaKeyEarTests {
    /// The compact row's height; x = 0 is the body's outer edge, positive x points away from the notch.
    private let rect = CGRect(x: 0, y: 0, width: 0, height: 38)

    @Test("the ear reaches its width past the body edge, as tall as the compact row only")
    func reachesOutward() {
        let path = MusicMediaKeyEarShape(width: 36).path(in: rect)
        #expect(path.contains(CGPoint(x: 18, y: 19)))
        #expect(path.contains(CGPoint(x: 35.5, y: 19)))
        #expect(!path.contains(CGPoint(x: 37, y: 19)))
        #expect(!path.contains(CGPoint(x: 18, y: 38.5)))
        #expect(path.boundingRect.maxY == 38)
    }

    @Test("its outer top flares into the screen edge like the island's, and its outer bottom is rounded")
    func outerCorners() {
        let path = MusicMediaKeyEarShape(width: 36).path(in: rect)
        #expect(path.contains(CGPoint(x: 37, y: 0.5)))
        #expect(!path.contains(CGPoint(x: 41, y: 5)))
        #expect(!path.contains(CGPoint(x: 35.5, y: 37.5)))
    }

    @Test("it tucks under the body, so no seam shows where they meet")
    func tucksUnderBody() {
        let path = MusicMediaKeyEarShape(width: 36).path(in: rect)
        #expect(path.contains(CGPoint(x: -0.5, y: 37.5)))
        #expect(path.contains(CGPoint(x: -12, y: 19)))
    }

    @Test("a closed ear draws nothing")
    func closed() {
        #expect(MusicMediaKeyEarShape(width: 0).path(in: rect).isEmpty)
    }

    @Test("the fillet bends the ear's bottom into the taller body's side")
    func fillet() {
        let path = MusicMediaKeyFilletShape(radius: 8).path(in: rect)
        #expect(path.contains(CGPoint(x: 0.5, y: 38.5)))
        #expect(!path.contains(CGPoint(x: 7, y: 45)))
        #expect(path.boundingRect.maxX <= 8)
        #expect(path.boundingRect.maxY <= 46)
        #expect(MusicMediaKeyFilletShape(radius: 0).path(in: rect).isEmpty)
    }

    @Test("the ear and its fillet are one outline, so a translucent fill never doubles up where they meet")
    func outline() {
        let path = MusicMediaKeyEarOutline(width: 36, filletRadius: 8).path(in: rect)
        #expect(path.contains(CGPoint(x: 18, y: 19)))
        #expect(path.contains(CGPoint(x: 0.5, y: 38.5)))
        #expect(!path.contains(CGPoint(x: 7, y: 45)))
        #expect(MusicMediaKeyEarOutline(width: 36, filletRadius: 0).path(in: rect).boundingRect.maxY == 38)
        #expect(MusicMediaKeyEarOutline(width: 0, filletRadius: 0).path(in: rect).isEmpty)
    }

    @Test("the fillet opens only with the peek and never wider than the ear", arguments: [
        (36.0, true, 8.0), (36.0, false, 0.0), (4.0, true, 4.0), (0.0, true, 0.0),
    ])
    func filletRadius(width: CGFloat, isPeekShown: Bool, expected: CGFloat) {
        #expect(MusicMediaKeyEar.filletRadius(width: width, isPeekShown: isPeekShown) == expected)
    }

    @Test("the ear springs out with a bounce and eases back without one; Reduce Motion fades it")
    func motion() {
        #expect(IslandAnimation.classicMediaKey(showing: true, reduceMotion: false) == .spring(duration: 0.45, bounce: 0.3))
        #expect(IslandAnimation.classicMediaKey(showing: false, reduceMotion: false) == .spring(duration: 0.45, bounce: 0))
        #expect(IslandAnimation.classicMediaKey(showing: true, reduceMotion: true) == .easeInOut(duration: 0.2))
    }
}

#if DEBUG
import SwiftUI
import Testing
@testable import IKonaPresentation
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicCompactView")
struct MusicCompactViewTests {
    enum PeekState: CaseIterable {
        case trackChange
        case artworkHover
        case hoverWithoutPeek
    }

    @Test("artwork grows outward whenever the peek room is open", arguments: PeekState.allCases)
    func artworkStaysClearOfNotch(state: PeekState) async throws {
        let player = MusicPreviewSupport.viewModel(observing: AsyncStream { continuation in
            continuation.yield(state == .hoverWithoutPeek ? nil : MusicPreviewSupport.playing)
            continuation.finish()
        })
        let observation = Task { await player.observe() }
        defer { observation.cancel() }
        if state != .hoverWithoutPeek {
            try #require(await eventually { player.trackPeekID != nil })
        }
        if state == .artworkHover { player.beginArtworkPeek() }
        // A peek adds 11 pt outside the same 38 pt compact side.
        let view = MusicCompactView(viewModel: player, mediaKeyViewModel: MusicPreviewSupport.mediaKeyViewModel(), side: .leading)
            .environment(\.islandHoverRegion, state == .trackChange ? nil : .leading)
            .padding(.leading, 7)
            .frame(width: 38, height: 38)
            .frame(width: state == .hoverWithoutPeek ? 38 : 49, alignment: .trailing)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let buffer = try #require(CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ))
        buffer.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let pixels = try #require(buffer.data).assumingMemoryBound(to: UInt8.self)
        let columns = (0..<image.width).filter { x in
            (0..<image.height).contains { y in pixels[y * image.width + x] >= 20 }
        }
        let first = try #require(columns.first)
        let last = try #require(columns.last)
        let width = last - first + 1
        #expect(last == image.width - 23) // The notch-side edge stays 11 pt clear in every state.
        #expect(width == (state == .hoverWithoutPeek ? 40 : 56))
    }
}
#endif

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
        let columns = try litColumns(of: view)
        let first = try #require(columns.first)
        let last = try #require(columns.last)
        #expect(last == columns.imageWidth - 11) // 5 pt from the notch in every state.
        #expect(last - first + 1 == (state == .hoverWithoutPeek ? 40 : 56))
    }

    @Test("on a pill the artwork keeps the outer alignment")
    func pillKeepsOuterAlignment() throws {
        let player = MusicPreviewSupport.viewModel(observing: AsyncStream { $0.finish() })
        let view = MusicCompactView(viewModel: player, mediaKeyViewModel: MusicPreviewSupport.mediaKeyViewModel(), side: .leading)
            .environment(\.islandHasNotch, false)
            .padding(.leading, 7)
            .frame(width: 38, height: 38)
        #expect(try litColumns(of: view).first == 14)
    }

    /// The pixel columns `view` draws in at scale 2.
    private func litColumns(of view: some View) throws -> LitColumns {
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
        return LitColumns(imageWidth: image.width, first: columns.first, last: columns.last)
    }
}

private struct LitColumns {
    let imageWidth: Int
    let first: Int?
    let last: Int?
}
#endif

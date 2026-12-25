import CoreGraphics
import Foundation
import IKonaDomain
import ImageIO
@testable import IKonaPresentation
import Testing
import UniformTypeIdentifiers
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicViewModel artwork")
struct MusicViewModelArtworkTests {
    private let observeUseCase = StubObserveNowPlayingUseCase()
    private let viewModel: MusicViewModel

    init() {
        viewModel = MusicViewModel(
            observeNowPlayingUseCase: observeUseCase,
            sendPlaybackCommandUseCase: SpySendPlaybackCommandUseCase(),
            observeMusicPreferencesUseCase: StubObserveMusicPreferencesUseCase(),
            observeAudioLevelsUseCase: StubObserveAudioLevelsUseCase(),
            openNowPlayingAppUseCase: SpyOpenNowPlayingAppUseCase()
        )
    }

    private static func png(width: Int) throws -> Data {
        let context = try #require(CGContext(
            data: nil, width: width, height: width, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(srgbRed: 0.9, green: 0.5, blue: 0.1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: width))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private static func session(artwork: Artwork?) -> NowPlaying {
        NowPlaying(
            track: Track(title: "Song", artist: "Artist", album: nil, duration: .seconds(200)),
            isPlaying: true,
            elapsed: .zero,
            measuredAt: Date(timeIntervalSinceReferenceDate: 0),
            playbackRate: 1,
            sourceBundleID: nil,
            artwork: artwork
        )
    }

    @Test("the artwork shows decoded, with its tint")
    func decodes() async throws {
        let task = Task { await viewModel.observe() }
        observeUseCase.send(Self.session(artwork: Artwork(id: "a", data: try Self.png(width: 40))))
        #expect(await eventually { viewModel.artworkImage?.width == 40 })
        #expect(viewModel.artworkTint != nil)
        task.cancel()
    }

    @Test("a session without artwork clears the picture and the tint")
    func clears() async throws {
        let task = Task { await viewModel.observe() }
        observeUseCase.send(Self.session(artwork: Artwork(id: "a", data: try Self.png(width: 40))))
        #expect(await eventually { viewModel.artworkImage != nil })
        observeUseCase.send(Self.session(artwork: nil))
        #expect(await eventually { viewModel.artworkImage == nil && viewModel.artworkTint == nil })
        task.cancel()
    }

    @Test("a newer artwork is never replaced by an older one decoded later")
    func keepsNewest() async throws {
        let task = Task { await viewModel.observe() }
        // The large picture takes longer to decode than the small one sent right after it.
        observeUseCase.send(Self.session(artwork: Artwork(id: "large", data: try Self.png(width: 2_000))))
        observeUseCase.send(Self.session(artwork: Artwork(id: "small", data: try Self.png(width: 30))))
        #expect(await eventually { viewModel.artworkImage?.width == 30 })
        try await Task.sleep(for: .milliseconds(200))
        #expect(viewModel.artworkImage?.width == 30)
        task.cancel()
    }

    @Test("the artwork's identity changes with the picture, so the views cross-fade when it lands")
    func identityFollowsPicture() async throws {
        let task = Task { await viewModel.observe() }
        observeUseCase.send(Self.session(artwork: Artwork(id: "a", data: try Self.png(width: 40))))
        #expect(await eventually { viewModel.artworkImage?.width == 40 })
        #expect(viewModel.artworkImageID == "a")
        observeUseCase.send(Self.session(artwork: Artwork(id: "b", data: try Self.png(width: 2_000))))
        #expect(await eventually { viewModel.nowPlaying?.artwork?.id == "b" })
        if viewModel.artworkImage?.width == 40 {
            #expect(viewModel.artworkImageID == "a")
        }
        #expect(await eventually { (viewModel.artworkImage?.width ?? 40) != 40 })
        #expect(viewModel.artworkImageID == "b")
        observeUseCase.send(Self.session(artwork: nil))
        #expect(await eventually { viewModel.artworkImage == nil })
        #expect(viewModel.artworkImageID == nil)
        task.cancel()
    }
}

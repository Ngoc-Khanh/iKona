import AppKit
import AVFoundation
import SwiftUI

/// A bundled, silent video played in a loop by an `AVPlayerLayer`, so the media stack draws each frame
/// instead of SwiftUI. Transparent where the video has alpha.
public struct LoopingVideo: NSViewRepresentable {
    public enum Playback: Equatable {
        /// Looping from where it is.
        case playing
        /// Held on the frame it shows.
        case paused
        /// Held on the frame at this time.
        case still(at: Duration)
    }

    public let url: URL
    public let playback: Playback

    public init(url: URL, playback: Playback) {
        self.url = url
        self.playback = playback
    }

    public func makeNSView(context: Context) -> NSView {
        LoopingVideoView()
    }

    public func updateNSView(_ view: NSView, context: Context) {
        (view as? LoopingVideoView)?.show(url: url, playback: playback)
    }
}

/// Plays one `URL` with `AVPlayerLooper` and follows the requested `Playback`.
final class LoopingVideoView: NSView {
    private let playerLayer = AVPlayerLayer()
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var url: URL?
    private var playback: LoopingVideo.Playback?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.isOpaque = false
        playerLayer.videoGravity = .resizeAspect
        playerLayer.backgroundColor = nil
        playerLayer.isOpaque = false
        playerLayer.pixelBufferAttributes = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        layer?.addSublayer(playerLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Clicks and the pointer belong to the island behind the video.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }

    /// A view out of a window never plays; it resumes the requested playback when it is back.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            player?.pause()
        } else if let playback {
            apply(playback)
        }
    }

    func show(url: URL, playback: LoopingVideo.Playback) {
        if url != self.url { load(url) }
        // SwiftUI updates more often than the playback changes; reapplying a still would seek again.
        guard playback != self.playback else { return }
        self.playback = playback
        apply(playback)
    }

    private func load(_ url: URL) {
        self.url = url
        playback = nil
        let player = AVQueuePlayer()
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        player.allowsExternalPlayback = false
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        self.player = player
        playerLayer.player = player
    }

    private func apply(_ playback: LoopingVideo.Playback) {
        guard let player, window != nil else { return }
        switch playback {
        case .playing:
            player.play()
        case .paused:
            player.pause()
        case let .still(at: time):
            player.pause()
            let seconds = Double(time.components.seconds) + Double(time.components.attoseconds) / 1e18
            player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        }
    }
}

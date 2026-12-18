import AppKit
import IKonaDomain

/// Hosts SwiftUI above a single bounded system backdrop, shared by opening and closing.
final class IslandBackdropHostView: NSView {
    private var effectView: NSVisualEffectView?
    /// Glass behind the body, drawn by `glassRenderer` instead of the blurred backdrop.
    private var glassView: NSView?
    /// The appearance `glassView` was made for.
    private var glassAppearance: IslandAppearance?
    /// Whether the island may show the background through its body; reported only when it changes.
    private var isBackdropAvailable = false
    private var mask: IslandBackdropMask?
    private var layout: IslandLayout?
    private var mode = IslandMode.hidden
    private var isOnLockScreen = false
    private var islandAppearance = IslandAppearance.default
    private var bodyFrame = CGRect.zero
    private var backdropOpacity: Double = 0
    private var accessibilityObserver: (any NSObjectProtocol)?
    private var maskImages = IslandBackdropMaskCache<NSImage>(capacity: 3)
    private var preparation: (key: IslandBackdropMaskCache<NSImage>.Key, task: Task<Void, Never>)?

    private let glassRenderer: (any IslandGlassRenderer)?
    private let onBackdropAvailabilityChange: (Bool) -> Void

    init(
        contentView: NSView, glassRenderer: (any IslandGlassRenderer)?,
        onBackdropAvailabilityChange: @escaping (Bool) -> Void
    ) {
        self.glassRenderer = glassRenderer
        self.onBackdropAvailabilityChange = onBackdropAvailabilityChange
        super.init(frame: contentView.frame)
        wantsLayer = true
        contentView.autoresizingMask = [.width, .height]
        addSubview(contentView)
        accessibilityObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateEffect() }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    isolated deinit {
        preparation?.task.cancel()
        if let accessibilityObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(accessibilityObserver)
        }
    }

    func apply(mode: IslandMode, layout: IslandLayout?, isOnLockScreen: Bool, appearance: IslandAppearance) {
        self.mode = mode
        self.layout = layout
        self.isOnLockScreen = isOnLockScreen
        islandAppearance = appearance
        updateEffect()
        prepareMaskImage()
    }

    func setBodyFrame(_ frame: CGRect, opacity: Double) {
        bodyFrame = frame
        backdropOpacity = opacity
        if opacity == 0, mode != .expanded {
            removeEffect()
        } else if effectView == nil, glassView == nil {
            updateEffect()
        } else {
            placeEffect()
        }
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        super.resizeSubviews(withOldSize: oldSize)
        placeEffect()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        guard let effectView, let mask else { return }
        if let image = maskImage(for: mask) {
            effectView.maskImage = image
        }
    }

    private func removeEffect() {
        removeEffectView()
        reportBackdropAvailability(false)
    }

    private func removeEffectView() {
        removeGlassView()
        effectView?.removeFromSuperview()
        effectView = nil
        mask = nil
    }

    private func removeGlassView() {
        glassView?.removeFromSuperview()
        glassView = nil
        glassAppearance = nil
    }

    private func reportBackdropAvailability(_ isAvailable: Bool) {
        guard isBackdropAvailable != isAvailable else { return }
        isBackdropAvailable = isAvailable
        onBackdropAvailabilityChange(isAvailable)
    }

    private func updateEffect() {
        guard !isOnLockScreen, !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency,
              let layout, mode == .expanded || backdropOpacity > 0 else {
            removeEffect()
            return
        }
        // Liquid Glass, drawn by the island itself, samples the background behind the window.
        if let glassRenderer, usesGlass {
            if glassView == nil || glassAppearance != islandAppearance {
                removeEffectView()
                let glass = glassRenderer.makeGlassView(for: islandAppearance, cornerRadius: Self.glassCornerRadius)
                glassView = glass
                glassAppearance = islandAppearance
                addSubview(glass, positioned: .below, relativeTo: nil)
            }
            placeGlass()
            reportBackdropAvailability(true)
            return
        }
        removeGlassView()
        let nextMask = Self.mask(for: layout)
        if mask != nextMask {
            guard let image = maskImage(for: nextMask) else {
                removeEffect()
                return
            }
            mask = nextMask
            if let effectView {
                effectView.maskImage = image
            } else {
                let effect = IslandBackdropEffectView(frame: CGRect(origin: .zero, size: nextMask.size))
                effect.blendingMode = .behindWindow
                effect.state = .active
                effect.material = .hudWindow
                effect.maskImage = image
                effectView = effect
                placeEffect()
                addSubview(effect, positioned: .below, relativeTo: nil)
                reportBackdropAvailability(true)
                return
            }
        }
        placeEffect()
    }

    private static let glassCornerRadius: CGFloat = 32

    /// Whether the body is drawn by the glass renderer instead of the blurred backdrop.
    private var usesGlass: Bool { glassRenderer?.supports(islandAppearance) == true }

    /// The body's frame in AppKit coordinates. Under a notch the body's top is square, so the glass
    /// reaches a corner radius above the window, which clips its top corners; a floating body is
    /// rounded on all sides and gets the body's frame exactly.
    private func placeGlass() {
        guard let glassView else { return }
        let radius = layout?.hasNotch == true ? Self.glassCornerRadius : 0
        glassView.frame = CGRect(
            x: bounds.midX + bodyFrame.minX, y: bounds.maxY - bodyFrame.maxY,
            width: bodyFrame.width, height: bodyFrame.height + radius
        )
        glassView.alphaValue = backdropOpacity
        glassRenderer?.update(glassView, for: islandAppearance, bodyHeight: bodyFrame.height.rounded())
    }

    private func placeEffect() {
        placeGlass()
        guard let effectView, let mask else { return }
        let frame = mask.effectFrame(for: bodyFrame, in: bounds)
        if effectView.frame != frame {
            effectView.frame = frame
            effectView.setBoundsSize(mask.size)
        }
        effectView.alphaValue = backdropOpacity
    }

    private var backingScale: CGFloat { window?.backingScaleFactor ?? 1 }

    private static func mask(for layout: IslandLayout) -> IslandBackdropMask {
        IslandBackdropMask(
            bodySize: CGSize(width: layout.expandedSize.width, height: layout.expandedSize.height),
            hasNotch: layout.hasNotch
        )
    }

    /// Returns the cached image, drawing it now only if it was not prepared in time.
    private func maskImage(for mask: IslandBackdropMask) -> NSImage? {
        let key = IslandBackdropMaskCache<NSImage>.Key(mask: mask, scale: backingScale)
        if let image = maskImages.image(for: key) { return image }
        guard let image = Self.makeImage(for: key) else { return nil }
        maskImages.insert(image, for: key)
        return image
    }

    /// Draws the mask for the current layout off the main thread, so opening does not wait for it.
    private func prepareMaskImage() {
        guard let layout, !isOnLockScreen, !usesGlass else { return }
        let key = IslandBackdropMaskCache<NSImage>.Key(mask: Self.mask(for: layout), scale: backingScale)
        guard preparation?.key != key, maskImages.image(for: key) == nil else { return }
        preparation?.task.cancel()
        let task = Task { [weak self] in
            let cgImage = await Task.detached(priority: .utility) { Self.makeCGImage(for: key) }.value
            guard let self, !Task.isCancelled else { return }
            preparation = nil
            if let cgImage { maskImages.insert(NSImage(cgImage: cgImage, size: key.mask.size), for: key) }
        }
        preparation = (key, task)
    }

    /// AppKit maps this mask in backing pixels; a 1× bitmap only covers part of a Retina view.
    private static func makeImage(for key: IslandBackdropMaskCache<NSImage>.Key) -> NSImage? {
        makeCGImage(for: key).map { NSImage(cgImage: $0, size: key.mask.size) }
    }

    /// An alpha-only image: the backdrop reads only coverage, so colour channels would be wasted memory.
    private nonisolated static func makeCGImage(for key: IslandBackdropMaskCache<NSImage>.Key) -> CGImage? {
        let bitmap = key.mask.alphaBitmap(scale: key.scale)
        guard bitmap.width > 0, bitmap.height > 0, let context = CGContext(
            data: nil, width: bitmap.width, height: bitmap.height, bitsPerComponent: 8,
            bytesPerRow: bitmap.width, space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ), let data = context.data else { return nil }
        let rows = data.bindMemory(to: UInt8.self, capacity: context.bytesPerRow * bitmap.height)
        bitmap.bytes.withUnsafeBufferPointer { source in
            for row in 0..<bitmap.height {
                guard let base = source.baseAddress else { return }
                (rows + row * context.bytesPerRow).update(from: base + row * bitmap.width, count: bitmap.width)
            }
        }
        return context.makeImage()
    }
}

private final class IslandBackdropEffectView: NSVisualEffectView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

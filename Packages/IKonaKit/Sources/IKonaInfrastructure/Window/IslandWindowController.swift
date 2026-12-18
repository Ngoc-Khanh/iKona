import AppKit
import IKonaDomain

/// Hosts the island in an `IslandPanel` on the selected screen, reports the pointer and clicks, and
/// raises the panel above the lock screen while the screen is locked.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` ports would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class IslandWindowController: IslandWindowPresenter, IslandPointerSource, IslandLockScreenPresenter {
    private let geometry: IslandGeometry
    private let glassRenderer: (any IslandGlassRenderer)?
    private let panel = IslandPanel()
    private let lockScreenSpace = CGSLockScreenSpace()
    private var isOnLockScreen = false
    private var appearance = IslandAppearance.default
    private var mode = IslandMode.hidden
    private var display = IslandDisplay.automatic
    private var layout: IslandLayout?
    private var panelFrame = CGRect.zero
    private var compactExtent = (leading: CGFloat.zero, trailing: CGFloat.zero, bottom: CGFloat.zero)
    private var contentExpandedSize: IslandSize?
    private var pointerRegion: IslandHoverRegion?
    private var isPointerInside: Bool { pointerRegion != nil }
    private var layoutContinuations: [Int: AsyncStream<IslandLayout>.Continuation] = [:]
    private var pointerContinuations: [Int: AsyncStream<Bool>.Continuation] = [:]
    private var regionContinuations: [Int: AsyncStream<IslandHoverRegion?>.Continuation] = [:]
    private var clickContinuations: [Int: AsyncStream<Void>.Continuation] = [:]
    private var nextContinuationID = 0
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var screenObserver: (any NSObjectProtocol)?

    /// - Parameter glassRenderer: draws Clear and Glass; without one they use the Default backdrop.
    public init(geometry: IslandGeometry, glassRenderer: (any IslandGlassRenderer)?) {
        self.geometry = geometry
        self.glassRenderer = glassRenderer
        installMouseMonitors()
        observeScreenChanges()
        updateScreen()
    }

    isolated deinit {
        if let globalMouseMonitor { NSEvent.removeMonitor(globalMouseMonitor) }
        if let localMouseMonitor { NSEvent.removeMonitor(localMouseMonitor) }
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        layoutContinuations.values.forEach { $0.finish() }
        pointerContinuations.values.forEach { $0.finish() }
        regionContinuations.values.forEach { $0.finish() }
        clickContinuations.values.forEach { $0.finish() }
    }

    /// Sets the island's content. The Composition Root passes an `NSHostingView` as a plain `NSView`.
    public func attach(contentView: NSView, onBackdropAvailabilityChange: @escaping (Bool) -> Void) {
        panel.contentView = IslandBackdropHostView(
            contentView: contentView, glassRenderer: glassRenderer,
            onBackdropAvailabilityChange: onBackdropAvailabilityChange
        )
        updateBackdrop()
    }

    /// Receives the animated body frame, relative to the panel's top center, and its backdrop opacity.
    public func setBackdropFrame(_ frame: CGRect, opacity: Double) {
        (panel.contentView as? IslandBackdropHostView)?.setBodyFrame(frame, opacity: opacity)
    }

    /// Applies the user's expanded-body appearance preference to the system backdrop profile.
    public func setAppearance(_ appearance: IslandAppearance) {
        guard self.appearance != appearance else { return }
        self.appearance = appearance
        updateBackdrop()
    }

    /// The SwiftUI host reports how far its compact content extends beyond the normal island.
    public func setCompactExtent(leading: CGFloat, trailing: CGFloat, bottom: CGFloat) {
        compactExtent = IslandGeometry.clampedCompactExtent(leading: leading, trailing: trailing, bottom: bottom)
        updatePointerInside()
    }

    /// The SwiftUI host reports the expanded size its content asked for, or `nil` for the standard one.
    public func setExpandedSize(_ size: IslandSize?) {
        guard contentExpandedSize != size else { return }
        contentExpandedSize = size
        updateBackdrop()
        updatePointerInside()
    }

    // MARK: - IslandWindowPresenter

    public func apply(_ mode: IslandMode) async {
        self.mode = mode
        updateVisibility()
        updatePointerInside()
    }

    public func select(_ display: IslandDisplay) async {
        guard display != self.display else { return }
        self.display = display
        updateScreen()
    }

    public func layouts() async -> AsyncStream<IslandLayout> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: IslandLayout.self,
            bufferingPolicy: .bufferingNewest(1)
        )
        let id = makeContinuationID()
        layoutContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.layoutContinuations[id] = nil }
        }
        if let layout {
            continuation.yield(layout)
        }
        return stream
    }

    // MARK: - IslandLockScreenPresenter

    public func showOnLockScreen() async -> Bool {
        guard isOnLockScreen || lockScreenSpace.add(windowNumber: panel.windowNumber) else { return false }
        isOnLockScreen = true
        updateBackdrop()
        updatePointerInside()
        return true
    }

    public func removeFromLockScreen() async {
        guard isOnLockScreen else { return }
        lockScreenSpace.remove(windowNumber: panel.windowNumber)
        isOnLockScreen = false
        updateBackdrop()
        updatePointerInside()
    }

    // MARK: - IslandPointerSource

    public func pointerInsideChanges() async -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream.makeStream(of: Bool.self, bufferingPolicy: .bufferingNewest(1))
        let id = makeContinuationID()
        pointerContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.pointerContinuations[id] = nil }
        }
        continuation.yield(isPointerInside)
        return stream
    }

    public func pointerRegionChanges() async -> AsyncStream<IslandHoverRegion?> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: IslandHoverRegion?.self,
            bufferingPolicy: .bufferingNewest(1)
        )
        let id = makeContinuationID()
        regionContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.regionContinuations[id] = nil }
        }
        continuation.yield(pointerRegion)
        return stream
    }

    public func clicks() async -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let id = makeContinuationID()
        clickContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.clickContinuations[id] = nil }
        }
        return stream
    }

    // MARK: - Private

    private func makeContinuationID() -> Int {
        defer { nextContinuationID += 1 }
        return nextContinuationID
    }

    /// A hidden island rests behind the notch, where hovering it can expand it; without a notch the panel
    /// leaves the screen once the hide animation has played.
    static func staysOnScreen(mode: IslandMode, hasNotch: Bool) -> Bool {
        mode != .hidden || hasNotch
    }

    /// Only a hidden island behind the notch has no content to take a click; a compact island handles
    /// its clicks in SwiftUI, so a button inside it does not also expand it.
    static func clickExpands(mode: IslandMode, hasNotch: Bool) -> Bool {
        mode == .hidden && hasNotch
    }

    /// The screen's layout with the expanded size the content asked for; the panel keeps the screen's.
    private var contentLayout: IslandLayout? {
        guard let layout, let contentExpandedSize else { return layout }
        return layout.withExpandedSize(fitting: contentExpandedSize)
    }

    private func updateBackdrop() {
        (panel.contentView as? IslandBackdropHostView)?.apply(
            mode: mode, layout: contentLayout, isOnLockScreen: isOnLockScreen, appearance: appearance
        )
    }

    private func updateVisibility() {
        updateBackdrop()
        if Self.staysOnScreen(mode: mode, hasNotch: layout?.hasNotch ?? false) {
            panel.orderFrontRegardless()
        } else {
            orderOutAfterHideAnimation()
        }
    }

    private func orderOutAfterHideAnimation() {
        Task { [weak self] in
            try? await Task.sleep(for: IslandMetrics.hideDelay)
            guard let self, !Self.staysOnScreen(mode: self.mode, hasNotch: self.layout?.hasNotch ?? false) else {
                return
            }
            self.panel.orderOut(nil)
        }
    }

    private func installMouseMonitors() {
        // Mouse monitors track the pointer without Accessibility permission.
        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown]
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] event in
            self?.handle(event)
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    private func handle(_ event: NSEvent) {
        updatePointerInside()
        guard event.type == .leftMouseDown,
              Self.clickExpands(mode: mode, hasNotch: layout?.hasNotch ?? false),
              isPointerInside
        else { return }
        clickContinuations.values.forEach { $0.yield() }
    }

    private func observeScreenChanges() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateScreen() }
        }
    }

    static func ignoresMouseEvents(mode: IslandMode, isPointerInside: Bool) -> Bool {
        !((mode == .expanded || mode == .compact) && isPointerInside)
    }

    private func updatePointerInside() {
        guard let layout = contentLayout else { return }
        let islandRect = geometry.islandRect(for: mode, layout: layout, panelFrame: panelFrame)
        let point = NSEvent.mouseLocation
        // On the lock screen the island only shows status: it neither reacts to the pointer nor takes clicks.
        let region = isOnLockScreen ? nil : IslandGeometry.hoverRegion(
            of: point, in: islandRect, notchWidth: CGFloat(layout.notchWidth),
            leading: mode == .compact ? compactExtent.leading : 0,
            trailing: mode == .compact ? compactExtent.trailing : 0,
            bottom: mode == .compact ? compactExtent.bottom : 0, previous: pointerRegion
        )
        let isInside = region != nil
        // The peek is passive. Track it for hover without taking clicks from the window underneath.
        let ignoresMouseEvents = isOnLockScreen
            || Self.ignoresMouseEvents(mode: mode, isPointerInside: IslandGeometry.contains(point, in: islandRect))
        if panel.ignoresMouseEvents != ignoresMouseEvents {
            panel.ignoresMouseEvents = ignoresMouseEvents
        }
        guard region != pointerRegion else { return }
        let wasInside = isPointerInside
        pointerRegion = region
        regionContinuations.values.forEach { $0.yield(region) }
        if isInside != wasInside {
            pointerContinuations.values.forEach { $0.yield(isInside) }
        }
    }

    private func updateScreen() {
        let screens = NSScreen.screens.enumerated().map { index, screen in
            ScreenDescriptor(screen: screen, isMain: index == 0)
        }
        guard let screen = geometry.selectScreen(screens, display: display) else { return }
        let newLayout = geometry.layout(for: screen)
        panelFrame = geometry.panelFrame(for: screen, layout: newLayout)
        panel.setFrame(panelFrame, display: true)
        if newLayout != layout {
            layout = newLayout
            layoutContinuations.values.forEach { $0.yield(newLayout) }
            updateVisibility()
        }
        updatePointerInside()
    }
}

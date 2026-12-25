import AppKit
import IKonaDomain

/// Hosts the island in an `IslandPanel` on the selected screen, reports the pointer and clicks, and
/// manages a separate lock-only panel while the screen is locked.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` ports would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class IslandWindowController: IslandWindowPresenter, IslandPointerSource, IslandLockScreenPresenter {
    let geometry: IslandGeometry
    private let glassRenderer: (any IslandGlassRenderer)?
    let screens: () -> [ScreenDescriptor]
    let pointerLocation: () -> CGPoint
    let panel = IslandPanel()
    let lockScreenWindow: IslandLockScreenWindow
    var isOnLockScreen: Bool { lockScreenWindow.isShown }
    private var appearance = IslandAppearance.default
    private(set) var mode = IslandMode.hidden
    private(set) var isExpandedMonitor = false
    private var display = IslandDisplay.automatic
    private var sizing = IslandPanelSizing()
    var layout: IslandLayout? { sizing.layout }
    var contentLayout: IslandLayout? { sizing.contentLayout }
    var compactHitState = IslandRenderedHitState<(row: CGRect, outline: CGPath)>()
    var expandedHitState = IslandRenderedHitState<CGPath>()
    var asideHitRect: CGRect?  // The droplet's square, panel-top coordinates: clicks only, no hover.
    private(set) var compactExtent = (leading: CGFloat.zero, trailing: CGFloat.zero, bottom: CGFloat.zero)
    private(set) var pillWidth: CGFloat?
    let pointerStreams = IslandPointerStreams()
    private var layoutContinuations: [Int: AsyncStream<IslandLayout>.Continuation] = [:]
    private var clickContinuations: [Int: AsyncStream<Void>.Continuation] = [:]
    private var nextContinuationID = 0
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var screenObserver: (any NSObjectProtocol)?

    /// - Parameter glassRenderer: draws Clear and Glass; without one they use the Default backdrop.
    public convenience init(geometry: IslandGeometry, glassRenderer: (any IslandGlassRenderer)?,
                            lockScreenSpace: CGSLockScreenSpace) {
        self.init(geometry: geometry, glassRenderer: glassRenderer, screens: {
            NSScreen.screens.enumerated().map { ScreenDescriptor(screen: $1, isMain: $0 == 0) }
        }, lockScreenWindow: IslandLockScreenWindow(space: lockScreenSpace))
    }

    convenience init(
        geometry: IslandGeometry, glassRenderer: (any IslandGlassRenderer)?, screens: @escaping () -> [ScreenDescriptor],
        addToLockScreen: @escaping (Int) -> Bool, removeFromLockScreen: @escaping (Int) -> Void
    ) {
        self.init(geometry: geometry, glassRenderer: glassRenderer, screens: screens,
                  lockScreenWindow: IslandLockScreenWindow(add: addToLockScreen, remove: removeFromLockScreen))
    }

    init(
        geometry: IslandGeometry, glassRenderer: (any IslandGlassRenderer)?, screens: @escaping () -> [ScreenDescriptor],
        lockScreenWindow: IslandLockScreenWindow = IslandLockScreenWindow(add: { _ in false }, remove: { _ in }),
        pointerLocation: @escaping () -> CGPoint = { NSEvent.mouseLocation }
    ) {
        self.lockScreenWindow = lockScreenWindow
        self.geometry = geometry
        self.glassRenderer = glassRenderer
        self.screens = screens
        self.pointerLocation = pointerLocation
        installMouseMonitors()
        observeScreenChanges()
        updateScreen()
    }

    isolated deinit {
        lockScreenWindow.hide()
        if let globalMouseMonitor { NSEvent.removeMonitor(globalMouseMonitor) }
        if let localMouseMonitor { NSEvent.removeMonitor(localMouseMonitor) }
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        layoutContinuations.values.forEach { $0.finish() }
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

    /// Receives one animation sample, including the visible compact click row (if any), in panel-top coordinates.
    public func setBackdropFrame(
        _ frame: CGRect, opacity: Double, layoutRevision: UInt64, monitorPresentationRevision: UInt64 = 0,
        compactHitRegion: (row: CGRect, outline: CGPath)? = nil, expandedMonitorOutline: CGPath? = nil
    ) {
        let hitFrameChanged = recordClickSample(compactHitRegion, expandedMonitorOutline: expandedMonitorOutline,
                                                layoutRevision: layoutRevision, presentationRevision: monitorPresentationRevision)
        if sizing.surfaceDidRender(revision: layoutRevision) {
            updatePanelFrame()
            updateVisibility()
            updatePointerInside(expandedSizeChanged: mode == .expanded)
        }
        guard sizing.contentLayout?.revision == layoutRevision else { return }
        (panel.contentView as? IslandBackdropHostView)?.setBodyFrame(frame, opacity: opacity)
        if hitFrameChanged { refreshClickRouting() }
    }

    /// Applies the user's expanded-body appearance preference to the system backdrop profile.
    public func setAppearance(_ appearance: IslandAppearance) {
        guard self.appearance != appearance else { return }
        self.appearance = appearance
        updateBackdrop()
    }

    /// The SwiftUI host reports how far its compact content extends beyond the compact island and, on a
    /// screen without a notch, how wide that island is drawn.
    public func setCompactExtent(leading: CGFloat, trailing: CGFloat, bottom: CGFloat, pillWidth: CGFloat? = nil) {
        self.pillWidth = pillWidth
        compactExtent = IslandGeometry.clampedCompactExtent(leading: leading, trailing: trailing, bottom: bottom)
        updatePointerInside()
    }

    /// Applies the host's resolved body size (`nil` uses the default). Call the returned closure
    /// when the host animation settles; an earlier transition cannot release a newer reserve.
    @discardableResult
    public func setExpandedSize(_ size: IslandSize?, layoutRevision: UInt64? = nil) -> (@MainActor () -> Void)? {
        guard layoutRevision == nil || layoutRevision == layout?.revision,
              let transition = sizing.setExpandedSize(size) else { return nil }
        updatePanelFrame()
        updateBackdrop()
        updatePointerInside(expandedSizeChanged: mode == .expanded)
        return { [weak self] in
            guard let self, self.sizing.finishTransition(transition) else { return }
            self.updatePanelFrame()
        }
    }

    /// Reserves transparent, noninteractive room without changing the body or the hit region.
    public func setCompactAdornmentReserve(halfWidth: CGFloat) {
        guard sizing.adornmentReserveHalfWidth != halfWidth else { return }
        sizing.adornmentReserveHalfWidth = halfWidth
        updatePanelFrame()
    }

    public func setMonitorKeyboardEligible(_ eligible: Bool) {
        panel.requestsMonitorKeyboardFocus = eligible
        panel.updateMonitorKeyboardEligibility(permitted: mode == .expanded && !isOnLockScreen)
    }

    // MARK: - IslandWindowPresenter

    public func apply(_ mode: IslandMode, monitorPresentationRevision: UInt64, isExpandedMonitor: Bool = false) async {
        compactHitState.apply(revision: monitorPresentationRevision, isActive: mode == .compact)
        self.isExpandedMonitor = mode == .expanded && isExpandedMonitor
        expandedHitState.apply(revision: monitorPresentationRevision, isActive: self.isExpandedMonitor)
        guard self.mode != mode else { refreshClickRouting(); return }
        self.mode = mode
        panel.updateMonitorKeyboardEligibility(permitted: mode == .expanded && !isOnLockScreen)
        updateVisibility()
        updatePointerInside()
    }

    public func select(_ display: IslandDisplay) async {
        guard display != self.display else { return }
        self.display = display
        updateScreen()
    }

    public func layouts() async -> AsyncStream<IslandLayout> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandLayout.self, bufferingPolicy: .bufferingNewest(1))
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

    // MARK: - IslandPointerSource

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

    private func updateBackdrop() {
        (panel.contentView as? IslandBackdropHostView)?.apply(
            mode: mode, layout: sizing.contentLayout, isOnLockScreen: isOnLockScreen, appearance: appearance
        )
    }

    func updateVisibility() {
        updateBackdrop()
        if isOnLockScreen || panel.isRetired {
            panel.orderOut(nil)
        } else if panel.holdsFloatingDeparture || Self.staysOnScreen(mode: mode, hasNotch: layout?.hasNotch ?? false) {
            panel.orderFrontRegardless()
        } else {
            orderOutAfterHideAnimation()
        }
    }

    private func orderOutAfterHideAnimation() {
        Task { [weak self] in
            try? await Task.sleep(for: IslandMetrics.hideDelay)
            guard let self, !self.panel.holdsFloatingDeparture,
                  !Self.staysOnScreen(mode: self.mode, hasNotch: self.layout?.hasNotch ?? false) else {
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
        updatePointerInside(isFromMovement: event.type == .mouseMoved)
        guard event.type == .leftMouseDown,
              Self.clickExpands(mode: mode, hasNotch: layout?.hasNotch ?? false),
              pointerStreams.region != nil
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

    private func updateScreen() {
        guard let screen = geometry.selectScreen(screens(), display: display) else { return }
        let revision = layout?.revision ?? 0
        let candidate = geometry.layout(for: screen, revision: revision)
        let layoutChanged = layout != candidate
        let newLayout = layoutChanged ? geometry.layout(for: screen, revision: revision &+ 1) : candidate
        sizing.select(screen, layout: newLayout, waitsForSurface: panel.contentView is IslandBackdropHostView)
        if let frame = sizing.lockScreenFrame(using: geometry) { lockScreenWindow.update(layout: newLayout, frame: frame) }
        if layoutChanged {
            clearClickSamples()
            layoutContinuations.values.forEach { $0.yield(newLayout) }
        }
        guard !sizing.awaitsSurface else { return }
        updatePanelFrame()
        if layoutChanged { updateVisibility() }
        updatePointerInside(expandedSizeChanged: layoutChanged && mode == .expanded)
    }

    var lockScreenFrame: CGRect? { sizing.lockScreenFrame(using: geometry) }

    private func updatePanelFrame() {
        guard let frame = sizing.panelFrame(using: geometry), frame != panel.frame else { return }
        panel.setFrame(frame, display: true)
    }
}

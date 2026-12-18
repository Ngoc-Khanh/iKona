import AppKit
import ApplicationServices
import IKonaDomain

/// Media keys through AppKit event monitors. Listen-only: the playing app still receives every key.
///
/// A global monitor sees keys pressed in other apps only while iKona is trusted for Accessibility. Trust
/// has no notification, so it is polled once a second, but only while `accessChanges()` is subscribed
/// (Settings is open), never in the background. It is also checked when a press stream starts. The
/// monitors are installed again when access turns out to be granted. Marked `@MainActor` explicitly:
/// conforming to the `Sendable` port would otherwise make it nonisolated despite the target's default
/// isolation.
@MainActor
public final class AppKitMediaKeySource: MediaKeySource {
    private static let accessPollInterval = Duration.seconds(1)
    /// The Accessibility list in System Settings › Privacy & Security.
    private static let accessibilitySettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )
    /// `kAXTrustedCheckOptionPrompt`, spelled out: the imported global is not concurrency-safe.
    private static let promptOption = "AXTrustedCheckOptionPrompt"

    private var pressContinuations: [Int: AsyncStream<MediaKey>.Continuation] = [:]
    private var accessContinuations: [Int: AsyncStream<Bool>.Continuation] = [:]
    private var nextContinuationID = 0
    private var isTrusted = AXIsProcessTrusted()
    private var monitors: [Any] = []
    private var accessPolling: Task<Void, Never>?

    public init() {}

    isolated deinit {
        accessPolling?.cancel()
        monitors.forEach(NSEvent.removeMonitor)
        pressContinuations.values.forEach { $0.finish() }
        accessContinuations.values.forEach { $0.finish() }
    }

    public func mediaKeyPresses() async -> AsyncStream<MediaKey> {
        let (stream, continuation) = AsyncStream.makeStream(of: MediaKey.self, bufferingPolicy: .bufferingNewest(4))
        let id = makeContinuationID()
        pressContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.removePressSubscriber(id) }
        }
        refreshAccess()
        if monitors.isEmpty { installMonitors() }
        return stream
    }

    public func accessChanges() async -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream.makeStream(of: Bool.self, bufferingPolicy: .bufferingNewest(1))
        let id = makeContinuationID()
        accessContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.removeAccessSubscriber(id) }
        }
        refreshAccess()
        continuation.yield(isTrusted)
        updatePolling()
        return stream
    }

    public func requestAccess() async {
        // The prompt also adds iKona to the Accessibility list, so the user only has to switch it on.
        _ = AXIsProcessTrustedWithOptions([Self.promptOption: true] as CFDictionary)
        if let url = Self.accessibilitySettingsURL {
            NSWorkspace.shared.open(url)
        }
        refreshAccess()
    }

    // MARK: - Monitors

    private func installMonitors() {
        let global = NSEvent.addGlobalMonitorForEvents(matching: .systemDefined) { [weak self] event in
            self?.handle(event)
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: .systemDefined) { [weak self] event in
            self?.handle(event)
            return event
        }
        monitors = [global, local].compactMap { $0 }
    }

    private func removeMonitors() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }

    private func handle(_ event: NSEvent) {
        guard let key = MediaKeyEventDecoder.mediaKey(subtype: event.subtype.rawValue, data1: event.data1) else {
            return
        }
        pressContinuations.values.forEach { $0.yield(key) }
    }

    // MARK: - Access

    private func refreshAccess() {
        let trusted = AXIsProcessTrusted()
        guard trusted != isTrusted else { return }
        isTrusted = trusted
        accessContinuations.values.forEach { $0.yield(trusted) }
        if trusted, !pressContinuations.isEmpty {
            removeMonitors()
            installMonitors()
        }
    }

    private func updatePolling() {
        let isNeeded = !accessContinuations.isEmpty
        if isNeeded, accessPolling == nil {
            accessPolling = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: Self.accessPollInterval)
                    self?.refreshAccess()
                }
            }
        } else if !isNeeded {
            accessPolling?.cancel()
            accessPolling = nil
        }
    }

    // MARK: - Subscribers

    private func makeContinuationID() -> Int {
        defer { nextContinuationID += 1 }
        return nextContinuationID
    }

    private func removePressSubscriber(_ id: Int) {
        pressContinuations[id] = nil
        if pressContinuations.isEmpty { removeMonitors() }
    }

    private func removeAccessSubscriber(_ id: Int) {
        accessContinuations[id] = nil
        updatePolling()
    }
}

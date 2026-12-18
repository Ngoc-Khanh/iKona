import Foundation
import IKonaDomain
import IOKit.ps

/// Reads the internal battery from IOKit and Low Power Mode from `ProcessInfo`. A run-loop source wakes
/// it only when a power source changes, so it costs nothing while idle.
@MainActor
public final class IOKitPowerSourceMonitor: PowerSourceMonitor {
    public init() {}

    public func statusChanges() async -> AsyncStream<BatteryStatus> {
        let (stream, continuation) = AsyncStream.makeStream(of: BatteryStatus.self, bufferingPolicy: .bufferingNewest(1))
        let subscription = PowerSourceSubscription { continuation.yield($0) }
        guard subscription.start() else {
            continuation.finish()
            return stream
        }
        continuation.onTermination = { _ in
            Task { @MainActor in subscription.stop() }
        }
        return stream
    }
}

/// One stream's observation: the IOKit run-loop source and the Low Power Mode observer. Emits only
/// values that differ from the last one.
@MainActor
private final class PowerSourceSubscription {
    private let parser = PowerSourceDescriptionParser()
    private let onChange: (BatteryStatus) -> Void
    private var last: BatteryStatus?
    private var runLoopSource: CFRunLoopSource?
    private var observer: (any NSObjectProtocol)?

    init(onChange: @escaping (BatteryStatus) -> Void) {
        self.onChange = onChange
    }

    /// Emits the current status and starts observing; `false` on a Mac without an internal battery.
    func start() -> Bool {
        guard let status = read() else { return false }
        last = status
        onChange(status)
        let context = Unmanaged.passUnretained(self).toOpaque()
        if let source = IOPSNotificationCreateRunLoopSource(powerSourcesChanged, context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = source
        }
        observer = NotificationCenter.default.addObserver(
            forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        return true
    }

    func stop() {
        if let runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes) }
        runLoopSource = nil
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
    }

    fileprivate func refresh() {
        guard let status = read(), status != last else { return }
        last = status
        onChange(status)
    }

    private func read() -> BatteryStatus? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        let descriptions = list.compactMap {
            IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any]
        }
        return parser.status(from: descriptions, isLowPowerModeEnabled: ProcessInfo.processInfo.isLowPowerModeEnabled)
    }
}

/// IOKit calls this on the main run loop; the context is the subscription, kept alive by its stream.
private nonisolated func powerSourcesChanged(_ context: UnsafeMutableRawPointer?) {
    guard let context else { return }
    let subscription = Unmanaged<PowerSourceSubscription>.fromOpaque(context)
    MainActor.assumeIsolated { subscription.takeUnretainedValue().refresh() }
}

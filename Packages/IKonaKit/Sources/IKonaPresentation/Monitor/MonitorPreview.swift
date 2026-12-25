#if DEBUG
import Foundation
import IKonaApplication
import IKonaDomain
import SwiftUI

enum MonitorPreview {
    static func viewModel() -> MonitorViewModel {
        MonitorViewModel(openMonitorUseCase: StubOpen(), observeMonitorReadingsUseCase: StubObserve(),
                         dismissIslandActivityUseCase: StubDismiss())
    }

    // Synthetic readings for development previews only.
    nonisolated static let history: [MonitorReading] = (0..<40).map { index in
        let fraction = 0.4 + sin(Double(index) / 3) * 0.16
        let time = Date(timeIntervalSinceReferenceDate: Double(index))
        let stamp = MonitorSampleStamp(sampledAt: time, sequence: UInt64(index), segment: 0)
        return MonitorReading(
            sampledAt: time, cpu: MonitorCPUUsage(busy: fraction, user: fraction * 0.8,
                                                 system: fraction * 0.2, idle: 1 - fraction, nice: 0),
            memory: MonitorMemory(totalBytes: 16_000_000_000, estimatedUsedBytes: 8_000_000_000,
                                  wiredBytes: 3_000_000_000, compressedBytes: 1_000_000_000),
            storage: MonitorStorage(totalBytes: 512_000_000_000, freeBytes: 170_000_000_000),
            battery: BatteryStatus(level: 0.72, isOnPowerAdapter: false),
            network: MonitorNetworkRate(downloadBytesPerSecond: 50_000 * fraction,
                                        uploadBytesPerSecond: 20_000 * (1 - fraction)),
            cpuSample: stamp, memorySample: stamp, networkSample: stamp
        )
    }

    private struct StubOpen: OpenMonitorUseCase { func execute(_ command: Void) async throws {} }
    private struct StubDismiss: DismissIslandActivityUseCase {
        func execute(_ command: DismissIslandActivityCommand) async throws {}
    }
    private struct StubObserve: ObserveMonitorReadingsUseCase {
        func execute(_ command: Void) async throws -> AsyncStream<MonitorSessionUpdate> {
            AsyncStream(bufferingPolicy: .unbounded) { continuation in
                for reading in MonitorPreview.history {
                    continuation.yield(.active(sessionID: 1, mode: .expanded, reading: reading))
                }
            }
        }
    }
}
#endif

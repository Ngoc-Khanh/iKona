import Foundation
import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
@testable import IKonaPresentation
import IKonaPresentationTestSupport
import Testing

@MainActor
@Suite("Monitor aside badge")
struct MonitorAsideBadgeTests {
    private let updates = StubObserveMonitorReadingsUseCase()

    private func makeViewModel() -> MonitorViewModel {
        MonitorViewModel(openMonitorUseCase: SpyOpenMonitorUseCase(), observeMonitorReadingsUseCase: updates,
                         dismissIslandActivityUseCase: SpyDismissIslandActivityUseCase())
    }

    @Test("keeps the last CPU reading after the session ends")
    func keepsLastCPU() async throws {
        let model = makeViewModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        try #require(await eventually { updates.subscriptions == 1 })
        let reading = MonitorReading(
            sampledAt: Date(timeIntervalSinceReferenceDate: 1),
            cpu: MonitorCPUUsage(busy: 0.5, user: 0.5, system: 0, idle: 0.5, nice: 0),
            memory: nil, storage: nil, battery: nil, network: nil
        )
        updates.send(.active(sessionID: 1, mode: .compact, reading: reading, modeRevision: 0))
        try #require(await eventually { model.lastCPUReading == reading })
        let withoutCPU = MonitorReading(
            sampledAt: Date(timeIntervalSinceReferenceDate: 2),
            cpu: nil, memory: nil, storage: nil, battery: nil, network: nil
        )
        updates.send(.active(sessionID: 1, mode: .compact, reading: withoutCPU, modeRevision: 0))
        try #require(await eventually { model.reading == withoutCPU })
        #expect(model.lastCPUReading == reading)
        updates.send(.inactive)
        try #require(await eventually { model.reading == nil })
        #expect(model.lastCPUReading == reading)
    }

    @Test("Monitor draws a badge when pushed aside")
    func providesBadge() {
        let provider = MonitorIslandContentProvider(viewModel: makeViewModel())
        let activity = IslandActivity(id: "monitor", kind: .monitor, priority: .normal, startedAt: .distantPast)
        #expect(provider.asideBadge(for: activity) != nil)
    }
}

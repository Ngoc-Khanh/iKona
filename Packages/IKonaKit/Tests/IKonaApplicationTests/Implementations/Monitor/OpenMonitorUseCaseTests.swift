import IKonaApplication
import IKonaApplicationTestSupport
import Testing

@Suite("OpenMonitorUseCase")
struct OpenMonitorUseCaseTests {
    @Test func publishesSameInteractiveActivityOnEveryRequest() async throws {
        let present = SpyPresentIslandActivityUseCase()
        let clock = StubTimeProvider()
        let useCase = DefaultOpenMonitorUseCase(presentIslandActivityUseCase: present, timeProvider: clock)

        try await useCase.execute()
        try await useCase.execute()

        let activities = await present.presented
        #expect(activities.count == 2)
        #expect(activities.map(\.id) == [MonitorIslandActivity.id, MonitorIslandActivity.id])
        #expect(activities.allSatisfy {
            $0.kind == .monitor && $0.priority == .normal && $0.prefersInteractivePreview && $0.startedAt == clock.now
        })
    }
}

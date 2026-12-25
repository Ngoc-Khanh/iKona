import IKonaDomain
import Foundation
@testable import IKonaPresentation
import Testing
import IKonaApplicationTestSupport
import IKonaPresentationTestSupport

@MainActor
@Suite("ClaudeUsageViewModel")
struct ClaudeUsageViewModelTests {
    private let observeUsage = StubObserveClaudeUsageUseCase()
    private let refresh = SpyRefreshClaudeUsageUseCase()
    private let observeIsland = StubObserveIslandStateUseCase()
    private let loadMascot = StubLoadClaudeMascotUseCase()
    private let dismiss = SpyDismissIslandActivityUseCase()

    private func makeViewModel(
        unopenedDelay: @escaping () async throws -> Void = { try await Task.sleep(for: .seconds(3_600)) }
    ) -> ClaudeUsageViewModel {
        ClaudeUsageViewModel(
            observeClaudeUsageUseCase: observeUsage,
            refreshClaudeUsageUseCase: refresh,
            observeIslandStateUseCase: observeIsland,
            loadClaudeMascotUseCase: loadMascot,
            dismissIslandActivityUseCase: dismiss,
            waitUnopened: unopenedDelay,
            currentDate: { Date(timeIntervalSinceReferenceDate: 0) }
        )
    }

    private func snapshot(_ used: [Double]) -> ClaudeUsageSnapshot {
        let windows: [ClaudeUsageLimit.Window] = [.session, .week]
        let limits = zip(windows, used).map { ClaudeUsageLimit(window: $0, used: $1, resetsAt: nil) }
        return ClaudeUsageSnapshot(usage: ClaudeUsage(limits: limits, readAt: Date()))
    }

    private func island(_ mode: IslandMode, kind: IslandActivityKind, id: String = "a") -> IslandSnapshot {
        let activity = IslandActivity(id: id, kind: kind, priority: .normal, startedAt: Date())
        return IslandSnapshot(mode: mode, displayedActivity: activity)
    }

    @Test("the ring shows the highest limit")
    func ring() async {
        let viewModel = makeViewModel()
        #expect(viewModel.ringFraction == nil)
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeUsage.send(snapshot([0.14, 0.75]))

        #expect(await eventually { viewModel.ringFraction == 0.75 })
        #expect(viewModel.level == .elevated)
    }

    @Test("a cost-only reading replaces the previous session and ring percentages")
    func costOnlyReplacesLimits() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUsage.send(snapshot([0.9]))
        #expect(await eventually { viewModel.ringFraction == 0.9 })

        observeUsage.send(ClaudeUsageSnapshot(usage: ClaudeUsage(report: .costOnly, readAt: .now)))
        #expect(await eventually { viewModel.snapshot.usage?.isCostOnly == true })
        #expect(viewModel.sessionLimit == nil)
        #expect(viewModel.ringFraction == nil)
        #expect(viewModel.highestLimit == nil)
    }

    @Test("pointing at a side opens the row below only when it has something to show")
    func hoverRow() async {
        let viewModel = makeViewModel()
        #expect(!viewModel.opensHoverRow(at: .leading))
        #expect(!viewModel.opensHoverRow(at: .trailing))
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeUsage.send(snapshot([0.4]))
        #expect(await eventually { viewModel.sessionLimit != nil })
        #expect(viewModel.opensHoverRow(at: .leading))
        #expect(viewModel.opensHoverRow(at: .trailing))
        #expect(!viewModel.opensHoverRow(at: .center))
        #expect(!viewModel.opensHoverRow(at: nil))

        observeUsage.send(ClaudeUsageSnapshot(usage: ClaudeUsage(report: .costOnly, readAt: .now)))
        #expect(await eventually { viewModel.snapshot.usage?.isCostOnly == true })
        #expect(viewModel.opensHoverRow(at: .leading))
        #expect(viewModel.opensHoverRow(at: .trailing))
    }

    @Test("the mascot tires, then sleeps", arguments: [
        (0.5, ClaudeUsageMascot.Pose.working), (0.9, .tired), (1.0, .sleeping),
    ])
    func pose(used: Double, expected: ClaudeUsageMascot.Pose) async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeUsage.send(snapshot([used]))

        #expect(await eventually { viewModel.ringFraction == used })
        #expect(viewModel.pose == expected)
    }

    @Test("opening the island on the usage asks for a fresh reading once")
    func expansion() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observeExpansion() }
        defer { task.cancel() }

        observeIsland.send(island(.expanded, kind: .music))
        observeIsland.send(island(.compact, kind: .claudeUsage))
        observeIsland.send(island(.expanded, kind: .claudeUsage))
        observeIsland.send(island(.expanded, kind: .claudeUsage))

        #expect(await eventually { refresh.triggers == [.viewing] })
        try? await Task.sleep(for: .milliseconds(50))
        #expect(refresh.triggers == [.viewing])
    }

    @Test("the refresh button asks for a reading now")
    func refreshNow() async {
        await makeViewModel().refreshNow()

        #expect(refresh.triggers == [.manual])
    }

    private var manual: String { ClaudeUsageActivityID.manual }

    @Test("usage opened from the menu leaves once the island collapses")
    func dismissAfterViewing() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observeExpansion() }
        defer { task.cancel() }

        observeIsland.send(island(.compact, kind: .claudeUsage, id: manual))
        observeIsland.send(island(.expanded, kind: .claudeUsage, id: manual))
        observeIsland.send(island(.compact, kind: .claudeUsage, id: manual))

        #expect(await eventually { await dismiss.dismissedIDs == [manual] })
    }

    @Test("peeking at manual usage counts as viewing without expanding")
    func dismissAfterPeek() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observeExpansion() }
        defer { task.cancel() }
        let outside = island(.compact, kind: .claudeUsage, id: manual)
        observeIsland.send(outside)
        observeIsland.send(IslandSnapshot(mode: .compact, displayedActivity: outside.displayedActivity, isPointerInside: true))
        observeIsland.send(outside)

        #expect(await eventually { await dismiss.dismissedIDs == [manual] })
        #expect(refresh.triggers.isEmpty)
    }

    @Test("usage opened from the menu and never looked at leaves by itself")
    func dismissUnopened() async {
        let viewModel = makeViewModel(unopenedDelay: {})
        let task = Task { await viewModel.observeExpansion() }
        defer { task.cancel() }

        observeIsland.send(island(.compact, kind: .claudeUsage, id: manual))

        #expect(await eventually { await dismiss.dismissedIDs == [manual] })
    }

    @Test("the session's usage stays after being looked at")
    func keepSession() async {
        let viewModel = makeViewModel(unopenedDelay: {})
        let task = Task { await viewModel.observeExpansion() }
        defer { task.cancel() }

        observeIsland.send(island(.expanded, kind: .claudeUsage, id: ClaudeUsageActivityID.session))
        observeIsland.send(island(.compact, kind: .claudeUsage, id: ClaudeUsageActivityID.session))
        try? await Task.sleep(for: .milliseconds(50))

        #expect(await dismiss.dismissedIDs.isEmpty)
    }

    @Test("the mascot's pictures are loaded once")
    func mascot() async throws {
        loadMascot.artwork = ClaudeMascotArtwork(still: try testImageData(width: 8, height: 4))
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        #expect(await eventually { viewModel.mascot?.still.images.first?.width == 8 })
        #expect(viewModel.mascot?.dancing == nil)
    }
}

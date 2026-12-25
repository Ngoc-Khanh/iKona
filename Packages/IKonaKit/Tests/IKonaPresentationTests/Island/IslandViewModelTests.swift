import Foundation
import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("IslandViewModel")
struct IslandViewModelTests {
    private let observeStateUseCase = StubObserveIslandStateUseCase()
    private let observeLayoutUseCase = StubObserveIslandLayoutUseCase()
    private let observeHoverUseCase = StubObserveIslandHoverUseCase()
    private let observePreferencesUseCase = StubObserveIslandPreferencesUseCase()
    private let dismissUseCase = SpyDismissIslandActivityUseCase()
    private let dismissAlertsUseCase = SpyDismissIslandAlertsUseCase()
    private let expandUseCase = SpyExpandIslandUseCase()
    private let music = IslandActivity(
        id: "music",
        kind: "music",
        priority: .normal,
        startedAt: Date(timeIntervalSinceReferenceDate: 0)
    )

    private func makeViewModel(
        availableAppearances: Set<IslandAppearance> = [.default, .clear, .glass]
    ) -> IslandViewModel {
        IslandViewModel(
            observeIslandStateUseCase: observeStateUseCase,
            observeIslandLayoutUseCase: observeLayoutUseCase,
            observeIslandHoverUseCase: observeHoverUseCase,
            observeIslandPreferencesUseCase: observePreferencesUseCase,
            dismissIslandActivityUseCase: dismissUseCase,
            dismissIslandAlertsUseCase: dismissAlertsUseCase,
            expandIslandUseCase: expandUseCase,
            availableAppearances: availableAppearances
        )
    }

    @Test("a new view model is hidden with nothing to show")
    func initialState() {
        let viewModel = makeViewModel()

        #expect(viewModel.mode == .hidden)
        #expect(viewModel.displayedActivity == nil)
        #expect(viewModel.layout == nil)
        #expect(!viewModel.isHovering)
        #expect(viewModel.hoverRegion == nil)
    }

    @Test("observing follows the region of the island under the pointer")
    func observeFollowsHover() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeHoverUseCase.send(.leading)
        #expect(await eventually { viewModel.hoverRegion == .leading })
        #expect(viewModel.isHovering)

        observeHoverUseCase.send(nil)
        #expect(await eventually { viewModel.hoverRegion == nil })
        #expect(!viewModel.isHovering)
    }

    @Test("a concealed island does not react to the pointer")
    func concealedIgnoresHover() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeStateUseCase.send(IslandSnapshot(mode: .hidden, displayedActivity: music, isConcealed: true))
        observeHoverUseCase.send(.center)
        #expect(await eventually { viewModel.isConcealed })
        #expect(viewModel.hoverRegion == nil)
        #expect(!viewModel.isHovering)

        observeStateUseCase.send(IslandSnapshot(mode: .compact, displayedActivity: music))
        #expect(await eventually { viewModel.hoverRegion == .center })
        #expect(viewModel.isHovering)
    }

    @Test("observing applies snapshots and layouts")
    func observeAppliesStreams() async {
        let viewModel = makeViewModel()
        let layout = IslandLayout(
            compactSize: IslandSize(width: 320, height: 32),
            expandedSize: IslandSize(width: 420, height: 180),
            notchWidth: 200
        )
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeStateUseCase.send(IslandSnapshot(mode: .compact, displayedActivity: music))
        observeLayoutUseCase.send(layout)

        #expect(await eventually { viewModel.mode == .compact && viewModel.layout == layout })
        #expect(viewModel.displayedActivity == music)
    }

    @Test("translucency remains eligible until the backdrop is removed", arguments: [IslandAppearance.clear, .glass])
    func translucentAppearance(_ appearance: IslandAppearance) async throws {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeStateUseCase.send(IslandSnapshot(mode: .expanded, displayedActivity: music))
        try #require(await eventually { viewModel.mode == .expanded })
        viewModel.setBackdropAvailable(true)
        #expect(!viewModel.showsLiquidGlass)

        var enabled = IslandPreferences.default
        enabled.appearance = appearance
        observePreferencesUseCase.send(enabled)
        try #require(await eventually { viewModel.appearance == appearance && viewModel.showsLiquidGlass })

        viewModel.setBackdropAvailable(false)
        #expect(!viewModel.showsLiquidGlass)
        #expect(viewModel.appearance == appearance)
        viewModel.setBackdropAvailable(true)
        #expect(viewModel.showsLiquidGlass)

        observeStateUseCase.send(IslandSnapshot(mode: .compact, displayedActivity: music))
        try #require(await eventually { viewModel.mode == .compact })
        #expect(viewModel.showsLiquidGlass)
        viewModel.setBackdropAvailable(false)
        #expect(!viewModel.showsLiquidGlass)
        #expect(viewModel.appearance == appearance)
        viewModel.setBackdropAvailable(true)
        observeStateUseCase.send(IslandSnapshot(mode: .expanded, displayedActivity: music))
        try #require(await eventually { viewModel.showsLiquidGlass })

        observePreferencesUseCase.send(.default)
        #expect(await eventually { !viewModel.showsLiquidGlass })
    }

    @Test("a stored Glass choice draws as Default when Glass is unavailable")
    func unavailableAppearance() async throws {
        let viewModel = makeViewModel(availableAppearances: [.default])
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        var glass = IslandPreferences.default
        glass.appearance = .glass
        observePreferencesUseCase.send(glass)
        observeStateUseCase.send(IslandSnapshot(mode: .expanded, displayedActivity: music))
        try #require(await eventually { viewModel.mode == .expanded })
        viewModel.setBackdropAvailable(true)
        #expect(viewModel.appearance == .default)
        #expect(!viewModel.showsLiquidGlass)
    }

    @Test("a compact card below the notch follows Clear and Glass; Default stays opaque")
    func cardTranslucency() async throws {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        observeStateUseCase.send(IslandSnapshot(mode: .compact, displayedActivity: music))
        try #require(await eventually { viewModel.mode == .compact })
        #expect(viewModel.cardTranslucency(roomBelow: 72) == 0)

        var glass = IslandPreferences.default
        glass.appearance = .glass
        observePreferencesUseCase.send(glass)
        try #require(await eventually { viewModel.appearance == .glass })
        #expect(viewModel.cardTranslucency(roomBelow: 72) == 1)
        #expect(viewModel.cardTranslucency(roomBelow: 0) == 0)

        observeStateUseCase.send(IslandSnapshot(mode: .expanded, displayedActivity: music))
        try #require(await eventually { viewModel.mode == .expanded })
        #expect(viewModel.cardTranslucency(roomBelow: 72) == 0)
    }

    @Test("follows the aside activity and closes the alerts through its use case")
    func asideActivity() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        let alert = IslandActivity(id: "battery", kind: "battery", priority: .high,
                                   startedAt: Date(timeIntervalSinceReferenceDate: 10), alertStyle: .expanded)
        observeStateUseCase.send(IslandSnapshot(mode: .expanded, displayedActivity: alert, asideActivity: music))
        #expect(await eventually { viewModel.asideActivity == music })
        #expect(viewModel.displayedActivity == alert)
        await viewModel.dismissAlerts()
        #expect(await dismissAlertsUseCase.callCount == 1)
    }

    @Test("dismiss forwards the activity id")
    func dismissForwards() async {
        await makeViewModel().dismiss(activityID: "music")

        #expect(await dismissUseCase.dismissedIDs == ["music"])
    }

    @Test("opening the island asks for a click expansion")
    func openExpandsWithClick() async {
        await makeViewModel().open()

        #expect(await expandUseCase.triggers == [.click])
    }

    @Test("layout observation continues after state observation fails")
    func observesLayoutAfterStateFailure() async throws {
        let failingStateUseCase = StubThrowingObserveIslandStateUseCase()
        let viewModel = IslandViewModel(
            observeIslandStateUseCase: failingStateUseCase,
            observeIslandLayoutUseCase: observeLayoutUseCase,
            observeIslandHoverUseCase: observeHoverUseCase,
            observeIslandPreferencesUseCase: observePreferencesUseCase,
            dismissIslandActivityUseCase: dismissUseCase,
            dismissIslandAlertsUseCase: SpyDismissIslandAlertsUseCase(),
            expandIslandUseCase: expandUseCase,
            availableAppearances: [.default, .clear, .glass]
        )
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        let layout = IslandLayout(
            compactSize: IslandSize(width: 320, height: 32),
            expandedSize: IslandSize(width: 420, height: 180),
            notchWidth: 200
        )
        try #require(await eventually { await failingStateUseCase.called })
        observeLayoutUseCase.send(layout)
        #expect(await eventually { viewModel.layout == layout })
    }

    @Test("dismiss returns normally when the use case fails")
    func dismissHandlesFailure() async {
        let failingDismissUseCase = StubThrowingDismissIslandActivityUseCase()
        let viewModel = IslandViewModel(
            observeIslandStateUseCase: observeStateUseCase,
            observeIslandLayoutUseCase: observeLayoutUseCase,
            observeIslandHoverUseCase: observeHoverUseCase,
            observeIslandPreferencesUseCase: observePreferencesUseCase,
            dismissIslandActivityUseCase: failingDismissUseCase,
            dismissIslandAlertsUseCase: SpyDismissIslandAlertsUseCase(),
            expandIslandUseCase: expandUseCase,
            availableAppearances: [.default, .clear, .glass]
        )
        await viewModel.dismiss(activityID: "music")
        #expect(await failingDismissUseCase.called)
    }
}

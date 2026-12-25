import IKonaDomain
@testable import IKonaPresentation
import IKonaPresentationTestSupport
import Testing

@MainActor
@Suite("IslandPullViewModel")
struct IslandPullViewModelTests {
    private final class TestClock {
        var now = ContinuousClock.now
    }

    private let clock = TestClock()
    private let confirm = SpyConfirmIslandPullUseCase()
    private let viewModel: IslandPullViewModel
    private let open = IslandPullViewModel.Context(isOpen: true, hasPage: true)

    init() {
        let clock = clock
        viewModel = IslandPullViewModel(
            observeIslandPullUseCase: StubObserveIslandPullUseCase(),
            confirmIslandPullUseCase: confirm,
            now: { clock.now }
        )
        viewModel.update(open)
    }

    private func pull(_ direction: IslandPullDirection = .down, travel: Double = 100) async {
        await viewModel.follow(IslandPull(direction: direction, travel: travel, isArmed: travel >= 80))
    }

    private func release(_ direction: IslandPullDirection = .down, travel: Double = 100) async {
        await viewModel.follow(IslandPull(direction: direction, travel: travel, isArmed: travel >= 80, phase: .released))
    }

    @Test("the island stretches under the hand and switches only on release")
    func switchesOnRelease() async {
        await pull()
        #expect(abs(viewModel.stretch - IslandPullStretch.height(forTravel: 100)) < 0.01, "\(viewModel.stretch)")
        #expect(!viewModel.isPageShown)
        #expect(viewModel.isPageMounted)

        await release()
        #expect(viewModel.stretch == 0)
        #expect(viewModel.isPageShown)
        #expect(viewModel.page == .shown)
        #expect(viewModel.base == .gone(towards: .down, reduceMotion: false))
    }

    @Test("pulling again goes back")
    func goesBack() async {
        await pull()
        await release()
        clock.now += .seconds(1)
        await pull(.up)
        #expect(viewModel.base == .waiting(for: .up, reduceMotion: false))
        await release(.up)
        #expect(!viewModel.isPageShown)
        #expect(viewModel.base == .shown)
    }

    private func click() async { await viewModel.follow(IslandPull(direction: .down, travel: 0, phase: .clicked)) }

    @Test("a click of the wheel switches down to the page and up from it, without a stretch")
    func clicks() async {
        await click()
        #expect(viewModel.isPageShown && viewModel.isPageMounted && viewModel.stretch == 0)
        #expect(viewModel.base == .gone(towards: .down, reduceMotion: false))
        await click()
        #expect(!viewModel.isPageShown && viewModel.base == .shown)
        #expect(viewModel.page == .gone(towards: .up, reduceMotion: false))
        #expect(await confirm.count == 0)
    }

    @Test("a click in the middle of a pull replaces it; one on an island that cannot be pulled does nothing")
    func clickInterrupts() async {
        await pull()
        await click()
        #expect(viewModel.isPageShown && viewModel.stretch == 0)
        viewModel.update(.init(isOpen: true, isAlert: true, hasPage: true))
        await click()
        #expect(viewModel.isPageShown)
    }

    @Test("a short pull and a cancelled one only spring back")
    func staysPut() async {
        await pull(travel: 40)
        await release(travel: 40)
        #expect(viewModel.stretch == 0)
        #expect(!viewModel.isPageShown)

        await pull()
        await viewModel.follow(IslandPull(direction: .down, travel: 100, isArmed: true, phase: .cancelled))
        #expect(viewModel.stretch == 0)
        #expect(!viewModel.isPageShown)
    }

    @Test("the haptic plays once each time the pull arms")
    func confirmsOnce() async {
        await pull(travel: 40)
        await pull(travel: 90)
        await pull(travel: 95)
        #expect(await confirm.count == 1)
        await pull(travel: 40)
        await pull(travel: 90)
        #expect(await confirm.count == 2)
    }

    @Test("an alert, a closed island or no page leaves the pull alone", arguments: [
        IslandPullViewModel.Context(isOpen: true, isAlert: true, hasPage: true),
        IslandPullViewModel.Context(isOpen: false, hasPage: true),
        IslandPullViewModel.Context(isOpen: true, hasPage: false),
    ])
    func ineligible(context: IslandPullViewModel.Context) async {
        viewModel.update(context)
        await pull()
        viewModel.update(open)
        await pull()
        await release()
        #expect(viewModel.stretch == 0)
        #expect(!viewModel.isPageShown)
        await pull()
        #expect(viewModel.stretch > 0)
    }

    @Test("an alert arriving mid-pull drops the pull and keeps the page")
    func alertInterrupts() async {
        await pull()
        await release()
        clock.now += .seconds(1)
        await pull()
        viewModel.update(.init(isOpen: true, isAlert: true, hasPage: true))
        #expect(viewModel.stretch == 0)
        await release()
        #expect(viewModel.isPageShown)
    }

    @Test("a closed island opens on its own content next time")
    func resets() async {
        await pull()
        await release()
        viewModel.update(.init(isOpen: false, hasPage: true))
        #expect(viewModel.isPageShown)
        #expect(await eventually { !viewModel.isPageShown })
        #expect(!viewModel.isPageMounted)
        #expect(viewModel.base == .shown)
    }

    @Test("each switch is a new opening; an alert passing over the page is not")
    func openings() async {
        let first = viewModel.opening
        await click()
        let second = viewModel.opening
        #expect(second != first)
        viewModel.update(.init(isOpen: false, isAlert: true, hasPage: true))
        viewModel.update(.init(isOpen: false, hasPage: true))
        viewModel.update(open)
        #expect(viewModel.opening == second && viewModel.isPageShown)
        await click()
        #expect(viewModel.opening != second)
    }

    @Test("an island that closed opens anew, also without a pull")
    func closingEndsTheOpening() async {
        let first = viewModel.opening
        viewModel.update(.init(isOpen: false, hasPage: true))
        #expect(viewModel.opening == first)
        #expect(await eventually { viewModel.opening != first })
    }

    @Test("a page that goes while the island closes leaves no reset behind for the next opening")
    func resetIsCancelled() async throws {
        await click()
        viewModel.update(.init(isOpen: false, hasPage: true))
        viewModel.update(.init(isOpen: false, hasPage: false))
        viewModel.update(open)
        await click()
        let opening = viewModel.opening
        try await Task.sleep(for: IslandAnimation.pullReset + .milliseconds(200))
        #expect(viewModel.isPageShown && viewModel.opening == opening)
    }

    @Test("turning the feature off brings the base back")
    func pageGoes() async {
        await pull()
        await release()
        viewModel.update(.init(isOpen: true, hasPage: false))
        #expect(!viewModel.isPageShown)
        #expect(viewModel.base == .shown)
    }

    @Test("Reduce Motion keeps the switch and the haptic without stretch, blur or drift")
    func reduceMotion() async {
        viewModel.update(.init(isOpen: true, hasPage: true, reduceMotion: true))
        await pull()
        #expect(viewModel.stretch == 0)
        #expect(await confirm.count == 1)
        await release()
        #expect(viewModel.isPageShown)
        #expect(viewModel.base == IslandPullLayer(opacity: 0, blurRadius: 0, offset: 0))
    }
}

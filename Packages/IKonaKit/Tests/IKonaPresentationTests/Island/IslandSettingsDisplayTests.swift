import IKonaDomain
import IKonaPresentation
import IKonaPresentationTestSupport
import Testing

@MainActor
@Suite("IslandSettingsViewModel displays")
struct IslandSettingsDisplayTests {
    private let builtIn = ConnectedDisplay(id: "built-in", name: "Color LCD")
    private let desk = ConnectedDisplay(id: "desk", name: "Studio Display")
    private let observeUseCase = StubObserveIslandPreferencesUseCase()
    private let updateUseCase = SpyUpdateIslandPreferencesUseCase()
    private let displaysUseCase = StubObserveConnectedDisplaysUseCase()

    /// A ViewModel that has loaded `display`, and the task that keeps it up to date.
    private func makeViewModel(
        display: IslandDisplay, offersAllDisplays: Bool = true
    ) async throws -> (IslandSettingsViewModel, Task<Void, Never>) {
        let viewModel = IslandSettingsViewModel(
            observeIslandPreferencesUseCase: observeUseCase, updateIslandPreferencesUseCase: updateUseCase,
            observeConnectedDisplaysUseCase: displaysUseCase, availableAppearances: [.default],
            offersAllDisplays: offersAllDisplays
        )
        let task = Task { await viewModel.observe() }
        var preferences = IslandPreferences.default
        preferences.display = display
        observeUseCase.send(preferences)
        try #require(await eventually { viewModel.isLoaded })
        return (viewModel, task)
    }

    @Test("the connected displays are listed as they come and go")
    func listsDisplays() async throws {
        let (viewModel, task) = try await makeViewModel(display: .automatic)
        defer { task.cancel() }
        #expect(viewModel.listedDisplays.isEmpty)
        displaysUseCase.send([builtIn, desk])
        #expect(await eventually { viewModel.listedDisplays == [builtIn, desk] })
        displaysUseCase.send([builtIn])
        #expect(await eventually { viewModel.listedDisplays == [builtIn] })
        #expect(!viewModel.isSelectedDisplayMissing)
    }

    @Test("a chosen display that is unplugged stays listed and is reported missing")
    func missingDisplay() async throws {
        let (viewModel, task) = try await makeViewModel(display: .specific(desk))
        defer { task.cancel() }
        #expect(viewModel.listedDisplays == [desk])
        #expect(!viewModel.isSelectedDisplayMissing, "unknown until the list arrives")
        displaysUseCase.send([builtIn])
        #expect(await eventually { viewModel.isSelectedDisplayMissing })
        #expect(viewModel.listedDisplays == [builtIn, desk])
        #expect(viewModel.selectedDisplay == .specific(desk))
        displaysUseCase.send([builtIn, desk])
        #expect(await eventually { !viewModel.isSelectedDisplayMissing })
        #expect(viewModel.listedDisplays == [builtIn, desk])
    }

    @Test("a display renamed since it was chosen is still the selected one")
    func renamedDisplay() async throws {
        let (viewModel, task) = try await makeViewModel(display: .specific(desk))
        defer { task.cancel() }
        let renamed = ConnectedDisplay(id: desk.id, name: "Studio Display (2)")
        displaysUseCase.send([builtIn, renamed])
        #expect(await eventually { viewModel.selectedDisplay == .specific(renamed) })
        #expect(viewModel.listedDisplays == [builtIn, renamed])
    }

    @Test("a build without All displays shows a saved All displays as Automatic, and keeps it saved")
    func allDisplaysNotOffered() async throws {
        let (viewModel, task) = try await makeViewModel(display: .all, offersAllDisplays: false)
        defer { task.cancel() }
        #expect(viewModel.selectedDisplay == .automatic)
        #expect(!viewModel.isSelectedDisplayMissing)
        #expect(await updateUseCase.updates.isEmpty)
    }

    @Test("choosing a display saves it")
    func choosesDisplay() async throws {
        let (viewModel, task) = try await makeViewModel(display: .automatic)
        defer { task.cancel() }
        await viewModel.setDisplay(.specific(desk))
        #expect(await updateUseCase.updates.map(\.display) == [.specific(desk)])
        #expect(viewModel.selectedDisplay == .specific(desk))
        await viewModel.setDisplay(.all)
        #expect(await updateUseCase.updates.last?.display == .all)
        #expect(viewModel.selectedDisplay == .all)
        #expect(!viewModel.isSelectedDisplayMissing)
    }
}

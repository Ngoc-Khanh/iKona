import IKonaApplication
import IKonaDomain
import Testing

@Suite("CheckForUpdatesUseCase")
struct CheckForUpdatesUseCaseTests {
    private func check(
        _ releases: [AppRelease], current: String, channel: ReleaseChannel
    ) async throws -> CheckForUpdatesResult {
        let useCase = DefaultCheckForUpdatesUseCase(releaseSource: StubReleaseSource(result: .success(releases)))
        return try await useCase.execute(CheckForUpdatesCommand(currentVersion: AppVersion(current)!, channel: channel))
    }

    @Test("a newer final release is offered")
    func newerStable() async throws {
        let result = try await check([makeRelease("1.0.0"), makeRelease("1.1.0")], current: "1.0.0", channel: .stable)
        #expect(result == .available(makeRelease("1.1.0")))
    }

    @Test("offers the highest eligible version even when it is not last")
    func highestEligibleVersion() async throws {
        let highest = makeRelease("1.2.0")
        let releases = [highest, makeRelease("1.1.0")]
        #expect(try await check(releases, current: "1.0.0", channel: .stable) == .available(highest))
    }

    @Test("only older or equal releases mean up to date")
    func upToDate() async throws {
        #expect(try await check([makeRelease("0.9.0"), makeRelease("1.0.0")], current: "1.0.0", channel: .stable) == .upToDate)
    }

    @Test("no releases at all mean up to date")
    func empty() async throws {
        #expect(try await check([], current: "1.0.0", channel: .beta) == .upToDate)
    }

    @Test("the stable channel ignores flagged and suffixed pre-releases")
    func stableIgnoresBetas() async throws {
        let releases = [makeRelease("1.1.0-beta"), makeRelease("1.2.0", prerelease: true)]
        #expect(try await check(releases, current: "1.0.0", channel: .stable) == .upToDate)
    }

    @Test("the beta channel is told about a newer beta")
    func betaSeesBetas() async throws {
        let releases = [makeRelease("1.0.0-beta", prerelease: true), makeRelease("1.0.1-beta", prerelease: true)]
        #expect(try await check(releases, current: "1.0.0", channel: .beta) == .available(releases[1]))
    }

    @Test("a beta build of 1.0.0 is told about the final 1.0.0, not its own beta")
    func betaBuildSeesFinal() async throws {
        #expect(try await check([makeRelease("1.0.0-beta", prerelease: true)], current: "1.0.0", channel: .beta) == .upToDate)
        #expect(try await check([makeRelease("1.0.0")], current: "1.0.0", channel: .beta) == .available(makeRelease("1.0.0")))
    }

    @Test("a source failure reaches the caller")
    func failure() async {
        let useCase = DefaultCheckForUpdatesUseCase(releaseSource: StubReleaseSource(result: .failure(.networkUnavailable)))
        await #expect(throws: UpdateCheckError.networkUnavailable) {
            try await useCase.execute(CheckForUpdatesCommand(currentVersion: AppVersion("1.0.0")!, channel: .stable))
        }
    }
}

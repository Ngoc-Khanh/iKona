# Coding Conventions

The authoritative style and architecture guide for iKona. Follow it in every piece of code you write and
point out violations in review. If a decision conflicts with it, fix the decision, not the guide — or
propose a change to this file first.

The big picture (layers, features, diagram) is in [ARCHITECTURE.md](ARCHITECTURE.md). This file covers the
rules a reviewer checks line by line.

Contents:

1. [Layout](#layout)
2. [Use cases](#use-cases)
3. [Domain](#domain)
4. [Ports and adapters](#ports-and-adapters)
5. [Presentation](#presentation)
6. [Composition Root](#composition-root)
7. [Naming](#naming)
8. [Code style](#code-style)
9. [Errors](#errors)
10. [Concurrency](#concurrency)
11. [Tests](#tests)

## Layout

```
Packages/IKonaKit/Sources/
├── IKonaDomain/            # depends on nothing
│   ├── Models/<Feature>/           # entities and value objects
│   ├── Errors/<Feature>/           # one error enum per feature/resource
│   ├── Events/<Feature>/           # domain events (values)
│   ├── Services/<Feature>/         # pure business rules shared by use cases
│   ├── Utils/                      # pure helpers
│   └── Ports/                      # protocols implemented by Data / Infrastructure
│       ├── Repositories/
│       ├── System/
│       ├── Window/
│       └── Time/
├── IKonaApplication/       # depends on IKonaDomain only
│   ├── UseCase.swift
│   ├── Contracts/<Feature>/        # use case protocols + Command + Result
│   └── Implementations/<Feature>/  # Default… use cases
├── IKonaData/              # implements repository ports
│   ├── Persistence/
│   ├── Repositories/<Feature>/
│   └── Mappers/<Feature>/
├── IKonaInfrastructure/    # implements system, window and time ports
│   ├── Window/  System/  Media/  Time/
└── IKonaPresentation/      # depends on IKonaApplication contracts + IKonaDomain
    ├── DesignSystem/
    └── <Feature>/                  # Views and ViewModels
```

- Features: `Island`, `Music`, `Battery`, `Calendar`, `ClaudeUsage`, `Monitor`, `LockScreen`, `Settings`. Add a feature folder to a layer
  only when it has code there.
- `MenuBar` in Presentation is the app shell, not a feature. It may call any feature's use case contracts
  and use the Domain values their Commands and Results carry, but never another folder's Presentation types.
- A file in `<Layer>/<FeatureA>/` must not reference types from `<Layer>/<FeatureB>/`. The only exceptions
  point at Island, the host: calling **Island's use case contracts** (including the Domain values their
  Commands and Results carry, such as `IslandActivity`, `IslandSnapshot` and `IslandMode`), and, in
  Presentation, implementing Island's content-provider API (`IslandContentProvider`,
  `IslandHomeContentProvider`, `IslandPullPageProvider`, `IslandContentActions`, `IslandCompactExtent` with
  `islandCompactExtent(_:)`, `islandEntranceStep(_:)`, `IslandSharedElement` with
  `IslandSharedElementSlot`, and the environment values `isIslandContentVisible`, `islandOpening`,
  `islandHoverRegion` (which carries the Domain value `IslandHoverRegion`), `islandSharedElementMode`,
  `islandSharedElementSize`, `islandSharedElementCornerRadius` and `islandHasNotch`).
- Data and Infrastructure never import `IKonaApplication` or `IKonaPresentation`.
- Presentation never references a `Default…` use case, a repository implementation or an adapter.
- Every new module folder or significant export is reflected in `Packages/IKonaKit/README.md`.

## Use cases

Every operation the UI or another feature triggers is a use case.

```swift
// IKonaApplication/UseCase.swift
public protocol UseCase<Command, Result>: Sendable {
    associatedtype Command: Sendable
    associatedtype Result: Sendable
    func execute(_ command: Command) async throws -> Result
}

public extension UseCase where Command == Void {
    func execute() async throws -> Result { try await execute(()) }
}
```

```swift
// IKonaApplication/Contracts/Island/PresentIslandActivityUseCase.swift
public struct PresentIslandActivityCommand: Sendable, Equatable {
    public let activity: IslandActivity

    public init(activity: IslandActivity) { self.activity = activity }
}

public protocol PresentIslandActivityUseCase: UseCase<PresentIslandActivityCommand, Void> {}
```

```swift
// IKonaApplication/Implementations/Island/DefaultPresentIslandActivityUseCase.swift
public struct DefaultPresentIslandActivityUseCase: PresentIslandActivityUseCase {
    private let islandStateStore: IslandStateStore

    public init(islandStateStore: IslandStateStore) { self.islandStateStore = islandStateStore }

    public func execute(_ command: PresentIslandActivityCommand) async throws {
        await islandStateStore.present(command.activity)
    }
}
```

- Named `<Action><Resource>UseCase`, with `<Action><Resource>Command` and `<Action><Resource>Result`.
- **One contract file per use case**, holding the protocol, its Command and its Result.
- A use case without input uses `Void` as its Command and is called as `execute()`. A use case without
  output returns `Void`.
- A step shared by several use cases (load, change state, publish) is itself a use case behind its own
  contract, injected where needed. Apart from a feature's state `actor` shared by its use cases
  (e.g. `IslandStateStore`), `Implementations/` holds no helper types without a contract.
- A use case may depend on ports, domain services and other use case **contracts** — never on another
  `Default…` implementation.
- Store an injected use case in a property with the `UseCase` suffix:
  `private let presentIslandActivityUseCase: any PresentIslandActivityUseCase`.
- Command and Result may carry Domain value types directly. Add a separate type only when the shape
  differs.

## Domain

- Entities and value objects are `struct`/`enum`, `Sendable`, `Equatable` (and `Hashable`/`Identifiable`
  where useful). No classes in Domain models.
- Shared OS readings used by multiple features belong in `Models/System/` (for example, `BatteryStatus`).
  This does not permit features to depend on each other's models or logic.
- A pure rule used by two or more use cases lives in a **domain service**,
  `Services/<Feature>/<Role>.swift` (e.g. `IslandArbiter`). Domain services depend only on Domain models
  and ports and know nothing about commands, UI or AppKit. They are concrete types, not protocols.
- `Utils/` holds pure helpers only.
- Domain imports only Foundation (value types such as `Date`, `UUID`, `URL`, `Duration`).

## Ports and adapters

- All ports live in `IKonaDomain/Ports/<Kind>/`, one protocol per file.
- Ports are `Sendable` protocols with `async` methods; streams are `async` functions returning a new
  `AsyncStream` per call (see §Concurrency).
- **Repositories** (`Ports/Repositories/`) — iKona's own data, implemented in `IKonaData/Repositories/`.
- **System** (`Ports/System/`) — OS data and services (now playing, audio output, login item),
  implemented in `IKonaInfrastructure/System/` or `/Media/`.
- **Window** (`Ports/Window/`) — island window control, implemented in `IKonaInfrastructure/Window/`.
- **Time** (`Ports/Time/TimeProvider`) — current time and sleeping. Never call `Date()` or `Task.sleep`
  directly in Domain or Application.
- System wire formats (MediaRemote dictionaries, `NSScreen` values) are known only by
  Infrastructure. Domain and Application see Domain models only.
- Hand-written storage formats (keys, JSON shapes) live only in Data, converted by mappers in
  `Mappers/<Feature>/`.

## Presentation

- ViewModels are `@MainActor @Observable final class`, named `<Screen>ViewModel`, and depend only on use
  case contracts. Views hold them with `@State`.
- Views render state and forward user intents to their ViewModel. No business logic, no use case calls
  from views directly.
- Views receive their ViewModel through `init`; they never construct dependencies.
  `@Environment` carries UI values only (design tokens, metrics), never services or use cases.
- Every view has a `#Preview`, fed by a ViewModel built with use case doubles.
- Shared visual pieces (tokens, island shape, animations, reusable components) live in `DesignSystem/`.
- AppKit is not imported in Presentation, with one exception: an `NSViewRepresentable` in
  `DesignSystem/` that only draws an endless animation with Core Animation layers, so the render server
  runs it instead of SwiftUI. It takes values, returns `nil` from `hitTest` and holds no logic; the
  motion it plays is computed by a pure, tested type, or is a bundled, silent video looped by
  `AVPlayerLayer` (`LoopingVideo`). It may also take a stream of ready values from a ViewModel and set its
  layers to them (`WaveformBars.Feed`), so a value that changes many times a second never passes through
  SwiftUI; it reads the stream only while its window is visible.
- A Settings pane uses `SettingsPage` from `DesignSystem/Settings/` (tile, title, summary, master switch
  when the feature can be turned off, optional island preview). `AppDelegate` registers it with its
  `SettingsPaneGroup`, its `status` for the sidebar and a `follow` task; the window runs that task, so the pane
  does not observe the same things itself.
- Settings rows are a plain `Toggle` or menu `Picker` with a `SettingsRowLabel`, which dims with the row and takes a
  short detail line where the name is not enough. Only a choice of look gets pictures: `SettingsChoiceCards` for two to
  four options, at most one row in a pane, drawn with the pieces in `DesignSystem/Settings/Scene/` in a
  `<Feature>SettingsScene`. Name the result, not the mechanism ("Bars move with the music"). Missing access is a
  `SettingsAccessBanner`, shown only while it is missing.

### Island feature design

An Island feature supplies content through `IslandContentProvider`. The host owns the outline, notch
clearance, hover, opening and closing, and transitions between activities. A feature should not need
to know which activity it replaces. Start with `MusicIslandContentProvider` for a working example.

- **Compact is for recognition at a glance.** Put the identifying cue (icon or artwork) on the leading
  side and the current value or status on the trailing side. Leave the notch clear. Declare space needed
  at entry with `IslandContentProvider.compactEntryExtent(for:)` so the host opens to it in one motion.
  Declare the wider side's width with `compactContentWidth(for:)`; without a notch the island is sized from it.
  For a dynamic peek, request room with `islandCompactExtent(_:)`. Do not offset or resize the island
  from a feature.
- **Expanded is for detail and action.** Lead with the primary information, group related controls,
  and give secondary text less emphasis. For a status card, follow the Battery card for alignment and type
  hierarchy; take insets from [geometry.md](design/geometry.md#expanded-sizes) (the Battery card's own fit
  its capsule). A player or chart can use a different arrangement: share the hierarchy, not a fixed grid. The
  host places content below the notch unless the provider explicitly lays it out around the notch. Keep long
  lists scrollable without hiding the primary action.
- **Draw a moving piece once.** A cue that appears in both compact and expanded content (artwork, a
  meter) is a shared element: the provider lists it in `sharedElements`, draws it in `sharedElement(_:)`
  and places an `IslandSharedElementSlot` in each layout. The host draws one copy over both and moves it
  with the outline. The slot fixes the frame and corner radius only; state styling and its animation stay
  in the element view, which reads `islandSharedElementMode`. Session tasks stay on the compact or
  expanded view, never on the element, which comes and goes with its slots.
- **More room is a host decision.** Expanded content gets the screen's notch-based size by default.
  `IslandContentProvider.expandedExtent(for:)` can still request a smaller card; it cannot grow the
  standard size. A provider opts in to a different body size with `preferredExpandedSize(for:)`.
  The host bounds that request to the selected screen and keeps the island open when switching between
  expanded layouts. Features lay out content within the resolved size, not by resizing the outer frame.
  The window reserves room for the transition, but that extra space is not a hit target.
- **A pull shows one page.** Scrolling over the open island, or pressing the wheel, switches to the page of the one
  `IslandPullPageProvider` and back. The host owns the gesture, the stretch and the swap; the page only draws
  itself, and an area of it that scrolls keeps its own scrolling. An alert always covers the page.
- **Decoration does not take input.** Use `compactAdornment(for:edge:)` with
  `compactAdornmentOutset(for:)` for visuals outside the body; the outset reserves drawing room only.
  A provider that supports pinning uses `IslandContentActions.pin` and `isPinned`; the host owns that state.
- **Animate meaning inside the feature, not the switch to it.** A play/pause change may animate the
  artwork; a playback progress update should not replay the island entrance. Leave activity swaps and mode
  transitions to the host. To bring compact pieces in one after another, mark their order with
  `islandEntranceStep(_:)` instead of timing them yourself. Respect Reduce Motion for local effects and
  pause decorative loops when `isIslandContentVisible` is false. Reuse shared motion from `DesignSystem/`
  rather than copying springs.
- **An alert declares itself.** A notice that must take the island sets `IslandActivity.alertStyle` and
  priority `.high`; the host records and restores what was open. A standing activity sits below `.high`,
  and one that may be displaced supplies `asideBadge(for:)`, a badge of about 28 pt that keeps its own
  state current (one that only shows the last reading, like Monitor's, need not observe). Do not draw an
  aside droplet of your own or restore the island from a feature.

Sizes, type, colour, motion values and the notch clearance rules are in [DESIGN.md](DESIGN.md). Before
accepting a feature, run its [Verification](design/verification.md#verification): compact → expanded → compact and a
swap with another activity while compact and while expanded, measured against the notch. Also check that
controls remain reachable with long localized text and that Reduce Motion communicates the same state
without relying on movement.

## Composition Root

- Lives in `iKona/CompositionRoot/` in the app target and is the only place that calls initializers of
  repositories, adapters and `Default…` use cases.
- `AppContainer` holds shared adapters; each feature adds `AppContainer+<Feature>.swift` building its
  repositories and use cases (the counterpart of one module per resource).
- `ViewModelFactory` creates ViewModels.
- No logic beyond construction and wiring. No service locator, no global singletons, no `static shared`.

## Naming

Follow the [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).

| Kind                    | Rule                                                                  | Example                                                   |
| ----------------------- | --------------------------------------------------------------------- | --------------------------------------------------------- |
| File                    | Named after its primary type, UpperCamelCase                          | `DefaultPresentIslandActivityUseCase.swift`               |
| Type                    | UpperCamelCase, ends with its role                                    | `IslandViewModel`, `IslandRootView`, `SettingsMapper`     |
| Protocol                | Noun for the role, **no `I` prefix**, no `Protocol` suffix            | `SettingsRepository`, `NowPlayingSource`, `TimeProvider`  |
| Port implementation     | Technology or source as prefix, **no `Impl`**                         | `UserDefaultsSettingsRepository`, `CoreAudioOutputSource` |
| Use case implementation | `Default` + contract name                                             | `DefaultPresentIslandActivityUseCase`                     |
| Use case contract       | `<Action><Resource>UseCase` + `Command` + `Result`                    | `PresentIslandActivityUseCase`                            |
| Test double             | `Fake…` (working in-memory), `Stub…` (canned), `Spy…` (records calls) | `FakeSettingsRepository`, `SpyIslandWindowPresenter`      |
| Variable / function     | lowerCamelCase, full words                                            | `settingsRepository` — never `repo`, `vm`, `cfg`          |
| Enum case               | lowerCamelCase                                                        | `IslandMode.expanded`                                     |
| Constant                | `static let` inside a caseless `enum` namespace                       | `IslandMetrics.compactHeight`                             |
| Error type              | `<Feature or Resource>Error`                                          | `MusicError.commandFailed`                                |

Avoid names that clash with Apple frameworks (`Clock`, `Task`, `Settings`): prefer
`TimeProvider`, `AppSettings`.

## Code style

- Files stay at or under **300 lines**, tests included. Split by responsibility before exceeding it.
- Access control is explicit: cross-module API is `public`; everything else is as narrow as possible
  (`private` by default for members). Classes are `final` unless designed for subclassing.
- Durations use `Duration` (`.seconds(5)`, `.milliseconds(300)`), not `TimeInterval` literals or
  multiplied numbers.
- Never compare two `Date`s with `<=` or `>=`, tests included: the CI runner's macOS 27.0 lacks these
  operators, so every test bundle fails to load there. Write `!(b < a)` or `!(a < b)`; `<` and `>` are fine.
- No force unwrap (`!`), `try!` or `as!` outside tests and bootstrap code.
- Logging uses `os.Logger` with subsystem `dev.ngockhanh.iKona` and the layer or feature as category.
  No `print`.
- User-facing strings go through String Catalogs. In the package they live in
  `IKonaPresentation/Resources/Localizable.xcstrings` and are looked up with `bundle: .module`
  (`Text("…", bundle: .module)`, `String(localized: "…", bundle: .module)`). Every key has English (source)
  and Vietnamese. The brand name and language names (`iKona`, `English`, `Tiếng Việt`) are never
  translated: use `Text(verbatim:)` when they stand alone.
- No commented-out code; no `// TODO` without an issue link.

## Errors

- Each feature defines its errors in `IKonaDomain/Errors/<Feature>/` as an enum
  `<Feature or Resource>Error: Error, Sendable, Equatable`, one case per problem
  (`MusicError.sourceUnavailable`, `MusicError.commandFailed`).
- Use cases throw Domain errors only. Adapters translate system errors into Domain errors at the port
  boundary; never let `NSError`/`OSStatus` cross into Application.
- **Expected outcomes are values, not errors**: "nothing playing" is `nil`, not a thrown error.
- `fatalError`/`preconditionFailure` only in bootstrap code where failing must abort the app.
- Presentation maps errors to user-facing messages in the ViewModel.

## Concurrency

- Commands, Results, Domain models and port payloads are `Sendable` value types.
- Use case implementations are `struct`s; use an `actor` when they must hold mutable state.
- UI-bound state is `@MainActor`: ViewModels and window code. Shared application state (e.g.
  `IslandStateStore`) is an `actor` in `Implementations/<Feature>/`, observed through a use case that
  returns an `AsyncStream`.
- Blocking or slow work (system queries, file I/O) runs off the main actor. A system call that can block
  for long also stays off Swift's cooperative threads: the adapter runs it on a `BlockingCallQueue`
  (`BlockingCallQueue`).
- Long-running observation uses `AsyncStream`; the owner cancels its tasks when it goes away.
- New code reads a child process's output with `FileHandle.readabilityHandler`, not `FileHandle.bytes`.
  Every `AsyncBytes` in the process shares one serial queue, so a read waiting on a quiet pipe holds up
  every other reader.
- No `DispatchQueue`, completion handlers or Combine in new code, except inside an adapter wrapping an
  older Apple API.
- Package targets use Swift 6 language mode; `IKonaPresentation` and `IKonaInfrastructure` use
  `.defaultIsolation(MainActor.self)`.
- Ports expose streams as `async` functions returning a new `AsyncStream` per call, so a `@MainActor`
  adapter can implement them. A class in a `MainActor`-default target that conforms to a `Sendable` port
  is marked `@MainActor` explicitly; otherwise it is inferred nonisolated.

## Tests

- **Swift Testing** for all unit tests (`import Testing`, `@Suite`, `@Test`, `#expect`). Tests live in the
  package; the app target has no test targets, so keep logic out of the Composition Root.
- One test target per module: `Tests/<Module>Tests/`, with folders mirroring `Sources/<Module>/`.
- One test file per tested type: `<TypeName>Tests.swift`. Small use cases of one feature may share
  `<Feature>UseCasesTests.swift`; a use case with branching logic gets its own file.
- Test behaviour through the public API, covering success, failure and edge cases (empty input,
  cancellation, timeouts via a fake `TimeProvider`).
- What gets tested:
  - Domain models and services — directly.
  - Use cases — with `Fake…`/`Stub…` ports and use case doubles.
  - Data repositories and mappers — against an in-memory or temporary store.
  - ViewModels — with use case doubles.
  - Infrastructure — only its pure parts (geometry, mappers); the rest is covered by the manual test
    matrix in `DEVELOPMENT.md`.
- Test doubles live next to the tests that use them, in `Tests/<Module>Tests/Doubles/`. Move them to a
  shared test-support target only when two test targets need the same double.

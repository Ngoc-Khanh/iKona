# Architecture

How iKona is put together: the app, the package's layers, the feature boundaries and the main technical
risks. The rules a reviewer checks line by line are in [CONVENTIONS.md](CONVENTIONS.md); island visuals are
in [DESIGN.md](DESIGN.md).

## App and modules

iKona is a menu bar app on Apple Silicon (macOS 27.2+). It has no Dock icon; the island is a non-activating
panel. The app links the five Swift 6 layers of the local `IKonaKit` package and embeds a separate Music
helper. The App Sandbox is disabled for that helper: MediaRemote only answers Apple-signed processes.

The project supports English (development) and Vietnamese (`vi`). Info.plist purpose strings are written
in English in the build settings and translated in `iKona/InfoPlist.xcstrings`; the app's own strings live
in the `IKonaPresentation` String Catalog. The `IKonaReleaseChannel` Info.plist key comes from the
`IKONA_RELEASE_CHANNEL` build setting. If the value is missing or unrecognized, About uses `stable`.

The app's only network call is a GitHub Releases request through the `ReleaseSource` port, implemented
by `GitHubReleaseSource`. It runs only when the user selects **Check for Updates** in Settings → About.
The request uses no token and sends no account or personal data. Like any `URLSession` request, it
carries the default User-Agent, which includes the app name and build.

The package is organized by layer, then by feature. Arrows below point from a module to its dependency:

```mermaid
graph TD
    Root["iKona app<br/>Composition Root"]
    Presentation["IKonaPresentation<br/>SwiftUI · ViewModels"]
    Application["IKonaApplication<br/>use case contracts + implementations"]
    Data["IKonaData<br/>repositories · persistence"]
    Infrastructure["IKonaInfrastructure<br/>AppKit · NSPanel · system APIs · media"]
    Domain["IKonaDomain<br/>models · errors · rules · ports"]

    Root --> Presentation & Application & Data & Infrastructure
    Presentation --> Application & Domain
    Application --> Domain
    Data -->|implements ports| Domain
    Infrastructure -->|implements ports| Domain
```

Domain owns value types, business rules and ports. Application implements use cases against those ports.
Data provides adapters for iKona's own settings and preferences; Infrastructure provides adapters for macOS
services, time and the island window. Presentation renders state and sends intents through use case
contracts. See the [folder layout](CONVENTIONS.md#layout) and [package exports](../Packages/IKonaKit/README.md).

## Feature boundaries

- **Island** chooses the visible activity and hosts compact, expanded and home content.
- **Music** observes playback and provides player and audio output controls.
- **Battery** shows a short notice when a power adapter is connected ("Charging", even if macOS is not
  actively charging), the battery falls to a low threshold, or Low Power Mode turns on. Battery and adapter
  status come from public IOKit power-source APIs; Low Power Mode comes from `ProcessInfo`.
- **LockScreen** shows a lock icon in the island while the screen is locked and swings it open on unlock.
  Optional private CoreGraphics space calls raise the island above the lock screen; without them the
  feature stays off.
- **Settings** hosts the panes in a sidebar grouped by role; each feature owns its preferences and its
  pane. **MenuBar** is the app shell and can call any feature's use case contracts.

Features communicate through Island's use case contracts, not through each other's implementations.
Each feature supplies its own views through Island's content-provider API. The host need not import Music
to display a track.

## Composition Root and window

`iKona/CompositionRoot/` wires the app together. `AppContainer` and its feature extensions create shared
adapters and use cases; `ViewModelFactory` injects the contracts into ViewModels. `iKona/Edition/` groups
what a build adds on top of the shared host through one `AppEdition` value: content providers, Settings
panes, menu bar items, expanded appearances and long-running tasks. `FreeEdition` is the edition this
app builds. `AppDelegate` wraps `IslandRootView` in an `NSHostingView`. Infrastructure receives a plain `NSView`,
so `IslandWindowController` can manage the panel without importing Presentation. An edition may supply
its own appearance drawing through `IslandGlassRenderer` without changing the host's layout.
`IKonaKit` also vends `…TestSupport` libraries with shared test doubles; no app links them.

## Example: a track starts playing

1. The Music adapter reports playback through the Domain port `NowPlayingSource`.
2. `ObserveNowPlayingUseCase` publishes the Music activity through `PresentIslandActivityUseCase`.
3. `IslandArbiter` chooses which activity wins. The `IslandStateStore` actor holds the resulting state.
4. `IslandViewModel` observes snapshots through `ObserveIslandStateUseCase`; the island renders the winning
   activity with its registered provider. Window updates go through `IslandWindowPresenter`.

ViewModels and the panel run on the main actor. System queries run off it; long-lived observations use
`AsyncStream`. System calls that can block for long, such as Apple Events, run on a queue of their own
(`BlockingCallQueue`). The [concurrency rules](CONVENTIONS.md#concurrency) cover isolation and cancellation.

## Technical risks

- **Now Playing has no public API; `MediaRemote` is private and restricted on recent macOS** — Behind
  `NowPlayingSource`; a helper in an Apple-signed host. If Apple closes that path, Music degrades to
  "nothing playing" and nothing else breaks.
- **The helper depends on `/usr/bin/perl` shipping with macOS** — Located at run time; a missing helper or
  perl is logged and Music stays hidden.
- **App Sandbox blocks system integrations** — Sandbox disabled; self-signed builds for now, Developer ID
  distribution later.
- **Window behaviour: menu-bar level, full-screen apps, Spaces, Stage Manager** — Non-activating `NSPanel`;
  manual test matrix in `DEVELOPMENT.md`.
- **Showing the island on the lock screen needs private CoreGraphics space calls** — Resolved at run time;
  if a symbol is missing, the lock icon is not shown and the island is otherwise unaffected.
- **Notch geometry varies; many displays have no notch** — Pure, unit-tested frame calculation; floating
  fallback.
- **Click-through outside the island shape** — Size the panel for the widest supported island; toggle mouse
  handling by mode and pointer position, not panel bounds.
- **Media keys need Accessibility trust; a re-signed debug build may lose it** — Without trust only keys
  pressed while iKona is active are seen; Settings → Music shows the state and an Allow… button.
- **Always-on UI and polling cost energy** — Event-driven streams, no idle timers, long-running motion drawn
  by Core Animation, profile every milestone (see [DESIGN.md](DESIGN.md#cost)).
- **Feature isolation is only review-enforced** — Explicit rule in CONVENTIONS.md; reviewers check
  cross-folder references.
- **Third-party plugins (security, stability)** — Deferred; out-of-process (ExtensionKit/XPC) when the time
  comes.

# Architecture

How iKona is put together: the app, the package's layers, the feature boundaries and the main technical
risks. The rules a reviewer checks line by line are in [CONVENTIONS.md](CONVENTIONS.md); island visuals are
in [DESIGN.md](DESIGN.md).

## App and modules

iKona is a menu bar app on Apple Silicon (macOS 27.2+). It has no Dock icon; the island is a non-activating
panel. The app links the five Swift 6 layers of the local `IKonaKit` package and embeds a separate Music
helper. The App Sandbox is disabled for that helper: MediaRemote only answers Apple-signed processes.

The project supports English (development) and Vietnamese (`vi`). Info.plist purpose strings are written
in English, in the build settings (Apple Events) or `iKona/Info.plist` (system audio, calendars), and translated in
`iKona/InfoPlist.xcstrings`; the app's own strings live
in the `IKonaPresentation` String Catalog. The `IKonaReleaseChannel` Info.plist key comes from the
`IKONA_RELEASE_CHANNEL` build setting. If the value is missing or unrecognized, About uses `stable`.

The app's only network call of its own is a GitHub Releases request through the `ReleaseSource` port, implemented
by `GitHubReleaseSource`. It runs only when the user selects **Check for Updates** in Settings → About.
The request uses no token and sends no account or personal data. Like any `URLSession` request, it
carries the default User-Agent, which includes the app name and build. Claude Usage, when it is on, runs the
user's own `claude` command, which talks to Anthropic with the user's own sign-in; iKona only reads what it prints.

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
- **Battery** shows an alert card that opens by itself when a power adapter is connected (even if macOS is
  not actively charging), the battery falls to a low threshold, or Low Power Mode turns on. Clicking the
  drawn battery opens Battery settings. When macOS only later has a time to full, a compact notice shows it.
  Battery and adapter status come from public IOKit power-source APIs;
  Low Power Mode comes from `ProcessInfo`.
- **Calendar** shows the month and one day's events as the page a pull opens, the next event compactly while the
  island is otherwise empty, and an alert before an event starts. EventKit is read only through
  `CalendarEventSource`, after the user presses Allow; event titles stay in memory, only preferences and the
  identifiers of hidden calendars are stored. A Join button takes only `https` links of known meeting services.
- **ClaudeUsage** shows the session and weekly limits of the user's Claude Code plan, or an API badge when only a
  cost is known. It is off by default. It opens from the menu bar or a shortcut, and can stay on the island while
  Claude Code is in use. `ClaudeCommandLineUsageSource` runs `claude -p "/usage"`; `FSEventsClaudeActivitySource`
  watches Claude Code's folder for changes, so nothing runs while it is idle. The poses of the Clawd mascot are
  bundled with `IKonaInfrastructure`.
- **Monitor** shows CPU, estimated memory use, startup-volume capacity, battery and network throughput.
  Its code and tests are in the package, but the app does not use it for now.
- **LockScreen** shows a lock icon in the island while the screen is locked and swings it open on unlock,
  with a sound for each. The sounds are iKona's own, bundled with `IKonaInfrastructure`.
  The existing optional CoreGraphics space adapter raises a separate lock-only panel; the desktop panel
  never enters that space. Without the adapter the indicator stays off.
- **Settings** hosts the panes in a sidebar grouped by when people meet each feature; each feature owns its preferences and its
  pane. **MenuBar** is the app shell and can call any feature's use case contracts.

Features communicate through Island's use case contracts, not through each other's implementations.
Each feature supplies its own views through Island's content-provider API. The host need not import Music
to display a track.

### Pulling the open island

`ScrollWheelPullSource` (Infrastructure) turns scroll events and wheel clicks over the expanded body into `IslandPullInput`
and leaves alone events over an area that scrolls by itself. `ObserveIslandPullUseCase` feeds them to the
Domain's `IslandPullTracker`, which decides when a pull is armed and what a release means.
`IslandPullViewModel` maps the result to the stretch and to the page shown, and `ConfirmIslandPullUseCase`
gives the haptic. The page is not an activity: the arbiter does not know about it, so an alert takes the
island as usual.

### Monitor sampling

This describes the package code; no app wires it at the moment. Menu selection and the global Carbon shortcut share the Monitor ViewModel's intent path. The menu
remains usable if shortcut registration fails. Opening registers a normal-priority Island activity that
first appears compact, even if it must wait behind a higher-priority notice. Only a deliberately
pinned Monitor can take keyboard focus in the non-activating panel.

`ObserveMonitorReadingsUseCase` starts sampling only when Monitor is the displayed, non-concealed
activity and `ScreenLockSource` reports the session unlocked, independently of the lock indicator.
`DarwinMonitorMetricsSource` reads CPU and memory counters, startup-volume capacity and
local network interface counters using public macOS APIs off the main actor. Monitor reuses the
`PowerSourceMonitor` port for battery readings. CPU usage comes from tick deltas; network throughput
comes from byte deltas and elapsed time. Storage and network are read only while expanded, and
collapse resets the network baseline. Lock, replacement or concealment cancels the session; a later
session starts fresh. CPU, memory and network each retain a bounded series of actual samples from
up to the last 60 seconds in memory. Monitor does not persist them or send telemetry.

## Composition Root and window

`iKona/CompositionRoot/` wires the app together. `AppContainer` and its feature extensions create shared
adapters and use cases; `ViewModelFactory` injects the contracts into ViewModels. `iKona/Edition/` groups
what a build adds on top of the shared host through one `AppEdition` value: the container, content providers,
Settings panes and additions to the Lock Screen pane, menu bar items, expanded appearances and long-running tasks.
`FreeEdition` is the edition this app builds. `AppDelegate` wraps `IslandRootView` in an `NSHostingView`. Infrastructure receives a plain `NSView`,
so `IslandWindowController` can manage the panel without importing Presentation. An edition may supply
its own appearance drawing through `IslandGlassRenderer` without changing the host's layout.

A content provider may request an absolute expanded body size with `preferredExpandedSize(for:)`.
The host bounds it on the selected display, and the window reserves room for the outgoing and incoming
bodies during transitions without making the reserve interactive. `IslandWindowPresenter.apply` carries
the compact presentation revision from the snapshot; the window accepts compact hit samples only for
the matching presentation and display layout. `IslandPointerSource.pointerUpdates()` distinguishes
pointer movement from a geometry update, so resizing or moving a body does not invent a fresh hover.

### From a feature to the island

The app has one island, which follows Settings → Island → Which screen. `IslandWindowSession` groups what belongs to
it: its window, its `IslandStateStore`, and its hover, pull and full-screen tracking.

Features never see the store. `PresentIslandActivityUseCase` and the dismiss use cases talk to an
`IslandActivityRouter`, which decides where an activity goes. In this app the store is the router. An edition passes
its own router when it builds the container, so another way to place activities needs no change in a feature.

`IKonaKit` also vends `…TestSupport` libraries with shared test doubles; no app links them.

## Example: a track starts playing

1. The Music adapter reports playback through the Domain port `NowPlayingSource`.
2. `ObserveNowPlayingUseCase` publishes the Music activity through `PresentIslandActivityUseCase`.
3. The `IslandActivityRouter` hands it to the `IslandStateStore`. There `IslandArbiter` chooses which activity wins,
   and the store holds the resulting state.
4. `IslandViewModel` observes snapshots through `ObserveIslandStateUseCase`; the island renders the winning
   activity with its registered provider. Window updates go through `IslandWindowPresenter`.

ViewModels and the panel run on the main actor. System queries run off it; long-lived observations use
`AsyncStream`. System calls that can block for long, such as Apple Events, run on a queue of their own
(`BlockingCallQueue`). The [concurrency rules](CONVENTIONS.md#concurrency) cover isolation and cancellation.

## Technical risks

- **Now Playing has no public API; `MediaRemote` is private and restricted on recent macOS** — Behind
  `NowPlayingSource`; a helper in an Apple-signed host. If Apple closes that path, Music degrades to
  "nothing playing" and nothing else breaks.
- **The waveform follows the sound through a process tap** — Opt-in (System Audio Recording).
  `CoreAudioTapLevelSource` taps only the playing app by bundle ID, and only while its bars move. A refused
  permission is silent (the tap delivers zeros), and a browser may play from a process `TappedBundleIDs`
  does not know; both end in the usual loop after 5 s.
- **The helper depends on `/usr/bin/perl` shipping with macOS** — Located at run time; a missing helper or
  perl is logged and Music stays hidden.
- **App Sandbox blocks system integrations** — Sandbox disabled; self-signed builds for now, Developer ID
  distribution later.
- **Window behaviour: menu-bar level, full-screen apps, Spaces, Stage Manager** — Non-activating `NSPanel`;
  manual test matrix in `DEVELOPMENT.md`.
- **No public signal for Mission Control or an Entire Screen full-screen app** — `ScreenTakeoverSource`
  reads Mission Control from the Dock's unified log (`UnifiedLogStream` runs `/usr/bin/log stream` and
  restarts it if it exits; checked against the Dock's overlay window) and the Space type from private CoreGraphics calls resolved at run
  time. If those symbols are missing, full-screen apps are not detected and the island stays shown, as
  before. While either covers the island's screen, `MonitorScreenTakeoverUseCase` conceals the island with
  the host's collapse and brings it back compact.
- **Mission Control freezes a window's picture while it animates** (about 0.5 s on macOS 27), at any
  window level, so a collapse started then is never seen. `IslandPanel` is therefore `.transient`: macOS
  fades it out as Mission Control starts and returns it as it closes. The concealment above still resets
  what the island holds. The lock-screen window stays `.stationary`.
- **Showing the island on the lock screen needs private CoreGraphics space calls** — Resolved at run time;
  if a symbol is missing, the lock icon is not shown and the island is otherwise unaffected.
- **A blur whose strength fades needs a private Core Animation filter** — `IslandGradientBlur` looks up
  `variableBlur` at run time and sets it on the system effect view's backdrop layer. If the filter or that
  layer is gone, the body keeps a masked system material instead.
- **`claude -p "/usage"` text is not a stable interface** — Unmatched output is ignored and reported as
  unreadable; the parser is unit-tested.
- **Notch geometry varies; many displays have no notch** — Pure, unit-tested frame calculation; floating
  fallback.
- **Click-through outside the island shape** — Size the panel for the widest supported island; toggle mouse
  handling by mode and pointer position, not panel bounds.
- **Media keys need Accessibility trust; a re-signed debug build may lose it** — Without trust only keys
  pressed while iKona is active are seen; Settings → Music shows a banner with an Allow… button until access is given.
- **Always-on UI and polling cost energy** — Event-driven streams, no idle timers, long-running motion drawn
  by Core Animation, profile every milestone (see [motion.md](design/motion.md#cost)).
- **Feature isolation is only review-enforced** — Explicit rule in CONVENTIONS.md; reviewers check
  cross-folder references.
- **Third-party plugins (security, stability)** — Deferred; out-of-process (ExtensionKit/XPC) when the time
  comes.

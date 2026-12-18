# Development

## Requirements

- Apple Silicon Mac, macOS 27.2 or later
- Xcode 27.2 or later (Swift 6.4) at `/Applications/Xcode.app`

Make sure command-line tools use the full Xcode:

```bash
xcode-select -p
# expected: /Applications/Xcode.app/Contents/Developer
```

If it prints `/Library/Developer/CommandLineTools`, either switch once (admin required):

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

or prefix individual commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

## Run from Xcode

```bash
open iKona.xcodeproj
```

Scheme **iKona**, destination **My Mac**, ⌘R to run, ⌘U to test.

## Command line

```bash
# Build (Debug)
xcodebuild -project iKona.xcodeproj -scheme iKona -destination 'platform=macOS' build

# Release build
xcodebuild -project iKona.xcodeproj -scheme iKona -configuration Release build
```

To package a release for download, see [Release](#release).

Add `-derivedDataPath build/` to keep build products inside the repo (`build/` is git-ignored).

### Module package

```bash
swift build --package-path Packages/IKonaKit
swift test  --package-path Packages/IKonaKit
swift test  --package-path Packages/IKonaKit --filter IKonaApplicationTests
```

All tests live here; the Xcode project has no test targets.

### Continuous integration

`.github/workflows/ci.yml` runs the package tests and builds the app on every pull request and every push to
`main`.

## Adding code

Read [CONVENTIONS.md](CONVENTIONS.md) first. Where code goes:

| You are writing…                                   | Put it in                                                               |
| -------------------------------------------------- | ----------------------------------------------------------------------- |
| Entity, value object                               | `IKonaDomain/Models/<Feature>/`                                         |
| Error enum                                         | `IKonaDomain/Errors/<Feature>/`                                         |
| Pure rule shared by use cases                      | `IKonaDomain/Services/<Feature>/`                                       |
| Repository, system, window or time protocol (port) | `IKonaDomain/Ports/<Kind>/`                                             |
| Use case protocol + Command + Result               | `IKonaApplication/Contracts/<Feature>/`                                 |
| Use case implementation (`Default…`)               | `IKonaApplication/Implementations/<Feature>/`                           |
| Repository implementation, mapper, persistence     | `IKonaData/{Repositories,Mappers}/<Feature>/`, `IKonaData/Persistence/` |
| AppKit, window, system API, media adapter          | `IKonaInfrastructure/{Window,System,Media,Time}/`                       |
| View, ViewModel                                    | `IKonaPresentation/<Feature>/`                                          |
| Shared tokens and components                       | `IKonaPresentation/DesignSystem/`                                       |
| Constructing and wiring objects                    | `iKona/CompositionRoot/AppContainer+<Feature>.swift`                    |
| Tests                                              | `Tests/<Module>Tests/`, mirroring the source folder                     |

A typical change, e.g. "send a playback command": Domain model/error → port (if new data) → contract →
`Default…` use case + tests → adapter + tests → ViewModel + tests → view → wiring in the Composition Root.

Files placed in `iKona/` join the app target automatically; do not edit
`project.xcproj` by hand.

## Debugging

- **Logs** — use `os.Logger`, then filter in Console.app or the terminal:
  ```swift
  import os
  let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Core")
  ```
  ```bash
  log stream --predicate 'subsystem == "dev.ngockhanh.iKona"' --level debug
  ```
- **Previews** — every view has a `#Preview`; open the canvas with ⌥⌘↩. Preview island states by feeding
  a ViewModel built with use case doubles (see the `…PreviewSupport.swift` files).
- **Island window** — use _Debug View Hierarchy_ in Xcode; for frame issues log `NSScreen.frame`,
  `visibleFrame`, `safeAreaInsets` and the computed island frame.
- **Notch clearance** — with the app running and the state on screen, run
  `swift scripts/island-clearance.swift --frames 20 --interval-ms 30`. It captures the compact island,
  prints each side's content range and gap to the notch, keeps the frames in `/tmp/ikona-island-clearance`
  and fails below a 4 pt gap. Options and the full check are in [DESIGN.md](DESIGN.md#verification).
- **Music helper** — the app runs `/usr/bin/perl` loading the embedded `IKonaMediaRemoteHelper`; check it
  with `pgrep -fl IKonaMediaRemoteHelper` and the `Music` log category. To try the helper without the app:
  ```bash
  swift build --package-path Packages/IKonaKit --product IKonaMediaRemoteHelper
  perl -e 'use DynaLoader; my $h = DynaLoader::dl_load_file($ARGV[0], 0) or die; DynaLoader::dl_install_xsub("main::run", DynaLoader::dl_find_symbol($h, "ikona_mediaremote_run")); run();' "$PWD/Packages/IKonaKit/.build/debug/libIKonaMediaRemoteHelper.dylib"
  ```
  It prints one JSON line per change; type `toggle`, `next`, `previous` or `seek 30` and press Return.
- **Battery notices without a charger** — a Debug build launched with `IKONA_SIMULATE_BATTERY=1`
  replaces the battery with a scripted one that, every 6 s, plugs in (Charging), unplugs, falls to 20 %
  (Low Battery) and turns on Low Power Mode:
  ```bash
  open --env IKONA_SIMULATE_BATTERY=1 path/to/Debug/iKona.app
  ```
  Release builds ignore the variable.
- **Concurrency** — main-thread hangs: Instruments → _Time Profiler_ / _Swift Concurrency_.
- **Energy** — the island is always on; check Activity Monitor → Energy and Instruments → _Animation Hitches_
  after each milestone.
- **Clean build** — ⇧⌘K, or delete `~/Library/Developer/Xcode/DerivedData/iKona-*`.

## Manual test matrix (island milestones)

Run before closing any island/window milestone:

| Scenario                                                                                                                       | Check                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| ------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| MacBook with notch                                                                                                             | Island aligned to the notch, compact ↔ expanded animation                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| Display without notch / external display                                                                                       | Floating fallback position                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Plug / unplug display, change resolution                                                                                       | Island moves to the right screen                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Full-screen app, Mission Control, switching Spaces                                                                             | Island visible (or hidden per setting), never steals focus                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Show Demo Activity → click → dismiss (Debug)                                                                                   | With no other activity, choose Show Demo Activity. Hovering only swells the compact island; click it to expand, then click Dismiss; the island shows the music player until the pointer leaves, then rests behind the notch (without a notch it hides).                                                                                                                                                                                                                                                                                              |
| Menu bar items beside the notch while compact                                                                                  | With the demo compact, click an adjacent menu bar item; its menu opens without activating iKona.                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Light / dark mode, Reduce Motion, VoiceOver                                                                                    | Correct appearance and accessible labels                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Settings… (⌘,) from the menu bar, with another app in front                                                                    | The window opens in front on the first click. The sidebar groups the panes: General (General, Island), Activities (Music, Battery, Lock Screen), and finally iKona → About                                                                                                                                                                                                                                                                                                                                                                           |
| Settings → iKona → About (both editions)                                                                                       | Free shows Ko-fi and offers Download when an update is available; Pro shows a thank-you line and never offers Download. Check for Updates shows “Couldn’t check. Check your connection and try again.” while the core repo is private. Copy version puts the version and build on the clipboard. Open each link and check light and dark modes in English and Vietnamese. Verify the built app’s channel with `plutil -p …/Info.plist \| grep IKonaReleaseChannel`.                                                                                  |
| Settings: change options in a pane with a preview; turn its master switch, if any, off and on                                  | The preview follows each change at once and stays put while the form scrolls; the switch turns the feature off and on                                                                                                                                                                                                                                                                                                                                                                                                                                |
| Menu bar icon                                                                                                                  | A disabled "Version 1.0.0" line sits above Quit iKona, matching the target's version (no build number) ("Phiên bản …" in Vietnamese)                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Launch at login on → log out and in                                                                                            | iKona starts; off → it does not. "Requires approval" shows the note and Open Login Items… works                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Language → Tiếng Việt → Relaunch Now                                                                                           | iKona restarts with Vietnamese menus and Settings; System restores the system language                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Island → Display: Main display on a notched Mac with an external main display                                                  | The island moves to the external display; Automatic moves it back to the notch                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| Island → Expand on hover off                                                                                                   | Hovering the empty notch only swells it; a click expands it; leaving collapses it                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Island → Turn Expand on hover back on → Set Hover delay to 1.0 s                                                               | Hovering the empty notch expands it after about a second                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Compact island (music playing), any hover setting                                                                              | Hovering swells the island but never expands it; a click expands it; leaving collapses it                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| Force Touch trackpad, finger on it: move the pointer into the notch, out, and in again (resting, compact and expanded)         | The trackpad taps once on every entry, never on leaving; with Island → Haptic feedback off it never taps. A mouse never taps                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Compact island                                                                                                                 | Click inside the compact island over a menu bar item or app control. The island expands without activating iKona; the underlying target does not receive the click.                                                                                                                                                                                                                                                                                                                                                                                  |
| First open of each pane (General and Island) after app launch, with a delayed preferences load                                 | Each pane disables its controls until the stored values appear.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Change a General setting twice while its first save is pending                                                                 | The second change to that setting is ignored; reopening General shows the first saved value.                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Change an Island setting with a failing save                                                                                   | The controls return to the last observed preferences, not the attempted values.                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Play music in Music, Spotify and a browser tab                                                                                 | Each shows a compact island with artwork and a dancing waveform tinted by the artwork; the expanded player shows title, artist, artwork, elapsed/remaining time                                                                                                                                                                                                                                                                                                                                                                                      |
| Expanded player: play/pause, next, previous, drag the progress bar                                                             | Play/pause flips at once and paused artwork shrinks and dims; next/previous flip the artwork once, smoothly, never through "Not Playing", also on the first change after launch and going back (also in a browser, where the album art arrives late and cross-fades in), while the old title blurs out before the new one blurs in, never overlapping; dragging seeks and the player follows                                                                                                                                                         |
| Expanded player, accessory set to Shuffle, a browser playing                                                                   | No shuffle button; the output button shows the device in use (a MacBook for the built-in speakers), gray like the accessory                                                                                                                                                                                                                                                                                                                                                                                                                          |
| Expanded player, accessory set to Shuffle, with Spotify and with Music playing (a fresh install)                               | The button shows gray; its first press asks to control the player (Privacy & Security › Automation), then shuffle changes in the player and the button turns white. After Don't Allow the button hides                                                                                                                                                                                                                                                                                                                                               |
| Settings → Music → Accessory button                                                                                            | Offers None and Shuffle only; no repeat button shows in the player                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Change shuffle inside Spotify or Music while iKona's player is open                                                            | iKona's button follows within about a second                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Quit Spotify and Music, open iKona's player                                                                                    | Neither app launches                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Expanded player: press and release the title, with Spotify, Music and a browser playing (also with the player's window closed) | The title shrinks a little and dims while pressed; the playing app comes to the front and shows its window. Clicking the artist does nothing                                                                                                                                                                                                                                                                                                                                                                                                         |
| Expanded player: move the pointer over each control, then sweep it quickly across the row and off it                           | A faint rounded square shows behind the button under the pointer and follows it from button to button; after the quick sweep no square stays behind                                                                                                                                                                                                                                                                                                                                                                                                  |
| Music playing, island compact: point at the artwork                                                                            | Right away the island widens a little and grows down, without swelling, with "♪ title ∙ artist" (no album); a short line slides from the left into the centre, a long one scrolls; moving off the artwork shrinks it back                                                                                                                                                                                                                                                                                                                            |
| Music playing, island compact: rest the pointer on the waveform, then click                                                    | The waveform becomes a pause button; the click pauses without expanding the island; moving away shows the waveform again                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Next track while compact (also in a browser)                                                                                   | The island stays compact, the artwork flips once and the island peeks at the new track for the duration set in Settings → Music (2 s by default), or until a long title ∙ artist has scrolled to its end (then about 0.5 s more); with "When the track changes" off it does not                                                                                                                                                                                                                                                                      |
| Music paused and the island resting (also right after launching iKona), then play                                              | The black outline widens from the notch to the compact island in one piece and the artwork and waveform sharpen in; resuming the same track does not peek                                                                                                                                                                                                                                                                                                                                                                                            |
| Settings → Music → Quick Peek off                                                                                              | Neither the artwork nor a new track peeks; the other two options are dimmed                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| Settings → Music → Allow… (Accessibility)                                                                                      | The system prompt appears and System Settings opens on Accessibility; switching iKona on turns the row into "Allowed" within about a second. A re-signed debug build may need access granted again                                                                                                                                                                                                                                                                                                                                                   |
| Music playing, island compact: press ⏭, then ⏮ in another app                                                                  | Classic springs an ear out of the compact row on that side, then opens the track peek about 0.25 s later; the title row keeps its width under the notch, and the ear closes with the peek. Droplet pops out on that side on a sticky thread that snaps, rests apart for about 1.5 s, then sticks back and slides straight in. Try both sides in the top-attached Music preview. The player still skips and, with Droplet, the track peek keeps its timing. Repeat quickly; the latest press owns the hold. Reduce Motion fades the droplet in place. |
| Settings → Music → Show media keys off                                                                                         | ⏮/⏭ still skip tracks without a badge; the Accessibility row is dimmed                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Quit the player                                                                                                                | The island shrinks behind the notch about 3 s later                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| Nothing playing, hover the notch                                                                                               | The island opens on the player: the paused track, or "Not Playing" with a note placeholder; leaving shrinks it back behind the notch. Without a notch nothing appears                                                                                                                                                                                                                                                                                                                                                                                |
| Open and close the island repeatedly                                                                                           | The outline overshoots on open and settles without bounce on close; content trails the outline and never spills outside it                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Quit iKona                                                                                                                     | Music playback and island close cleanly                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Music playing, island compact, `top -pid $(pgrep -x iKona)` and the perl helper                                                | Record CPU; the helper should sit near 0 % between track changes (notification-driven, no polling)                                                                                                                                                                                                                                                                                                                                                                                                                                                   |

### Battery notices

| Action                                                                               | Expected                                                                                                                                                  |
| ------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Launch on battery, on the adapter and with Low Power Mode on                         | No notice at launch.                                                                                                                                      |
| Plug in the charger                                                                  | Green bolt and "Charging" beside the notch; the percentage and a green battery that fills; gone after the duration unless the pointer is over the notice. |
| Unplug the charger above the Low Battery threshold                                   | Nothing.                                                                                                                                                  |
| Fall to the threshold on battery (or set the threshold above the level, then unplug) | Red triangle and "Low Battery", the alert sound if on; once per crossing.                                                                                 |
| Turn on Low Power Mode in System Settings › Battery                                  | Yellow leaf and "Low Power Mode".                                                                                                                         |
| Click a notice                                                                       | A 344 × 96 card (220 pt notch): glyph, notice over "… until full" / "… remaining" / "Calculating…", percentage in the tint.                               |
| Plug in while Music is compact, then while it is expanded                            | The notice replaces Music and Music returns afterwards; expanded stays open and resizes to the card.                                                      |
| Settings › Battery › off while a notice shows                                        | The notice leaves at once; later changes show nothing.                                                                                                    |
| Hide label / Hide percentage                                                         | The compact island opens only to the room it needs. VoiceOver still reads the level.                                                                      |
| Vietnamese, Reduce Motion                                                            | Labels fit ("Nguồn điện thấp"); the charging glyph shows the current level at once.                                                                       |

While the Charging notice is up, the card can also show "Fully charged" or "Not charging".

### Lock screen

Lock with ⌃⌘Q (or the Apple menu) and unlock with Touch ID or the password.

| Action                                                        | Expected                                                                                                                                                                                                                |
| ------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Lock the screen                                               | The island stays put at the top while the lock screen comes in (it does not zoom or slide with the wallpaper) and shows a closed lock on the leading side; the notch stays clear. Hovering or clicking it does nothing. |
| Unlock                                                        | The shackle swings open; about a second later the island hides, or returns to Music if it was playing.                                                                                                                  |
| Lock while Music is compact, and while the island is expanded | The lock replaces Music; an expanded island closes to the compact lock. Music returns after unlocking.                                                                                                                  |
| Unlock, then lock again within a second                       | The lock closes again and stays.                                                                                                                                                                                        |
| Settings → Lock Screen: turn the toggle off, then lock        | No lock icon. After turning it back on, the next lock shows it again.                                                                                                                                                   |
| Lock with Reduce Motion on                                    | The open lock appears without the swing.                                                                                                                                                                                |
| Lock on a notched display and on a floating display           | The lock shows on the island's screen in both layouts.                                                                                                                                                                  |
| Unlock, then switch desktops and enter a full-screen app      | The island still appears on every desktop as before locking.                                                                                                                                                            |

## Release

Beta releases are signed with a self-signed certificate and packaged as a DMG until the app is
notarized with a Developer ID. Users install them with
[INSTALL.md](INSTALL.md).

```bash
# Once per Mac: create the signing identity (or restore it from a backup, see below)
scripts/create-signing-identity.sh

# Each release: archive Release, sign, verify, package
scripts/release.sh
```

`create-signing-identity.sh` keeps everything in `~/.ikona/signing/`, never in the repository: the
certificate and key (`iKona-signing.p12` and `p12-password`) and a dedicated keychain that `codesign`
reads without prompts. Back up the `.p12` and its password. Every release must use the same
certificate: the app's designated requirement names it, so macOS keeps Accessibility and other
permissions across updates. To move to another Mac, copy both files into `~/.ikona/signing/` and run
the script again.

Set `IKONA_RELEASE_CHANNEL` to `stable` for a final release or `beta` for a pre-release in the project's
build settings. A beta build with `MARKETING_VERSION` X must be tagged exactly `vX-beta`; a stable
build of X must be tagged `vX`. Give every new pre-release a new `MARKETING_VERSION`: a beta build
counts itself as `X-beta` when checking for updates, so do not reuse X with a tag like `vX-beta.2`.
`release.sh` prints the archived app's channel and expected tag.

`release.sh` archives without signing, signs the embedded framework and then the app with the
identity, checks the signature and designated requirement, and writes to `build/release/`:

| File                         | Purpose                                                     |
| ---------------------------- | ----------------------------------------------------------- |
| `iKona-<version>.dmg`        | The app, an Applications shortcut and both install guides   |
| `iKona-<version>.dmg.sha256` | Checksum to publish next to the DMG                         |
| `iKona-<version>.xcarchive`  | dSYMs for symbolicating crash reports; keep one per release |

Before publishing, raise `MARKETING_VERSION` (and the build number) in the target settings, then check
on a clean account or Mac: download the DMG through a browser, follow INSTALL.md, and confirm that
now playing appears and that Accessibility survives replacing the app with a newer build. While the
bundle keeps its quarantine attribute, Gatekeeper blocks the Music helper and shows a prompt on each
retry, so do not test the helper against a quarantined copy on a machine in use.

## Workflow

1. Branch from `main`: `git switch -c feat/<name>`.
2. Write code with tests; run module tests and the app build.
3. Commit with Conventional Commits (`feat(music): …`).
4. Push and open a pull request into `main`.

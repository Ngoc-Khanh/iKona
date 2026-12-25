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

Scheme **iKona**, destination **My Mac**, ⌘R to run. Tests run from the command line (see [Module package](#module-package)).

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
  and fails below a 4 pt gap. Options and the full check are in [verification.md](design/verification.md#verification).
- **Music helper** — the app runs `/usr/bin/perl` loading the embedded `IKonaMediaRemoteHelper`; check it
  with `pgrep -fl IKonaMediaRemoteHelper` and the `Music` log category. To try the helper without the app:
  ```bash
  swift build --package-path Packages/IKonaKit --product IKonaMediaRemoteHelper
  perl -e 'use DynaLoader; my $h = DynaLoader::dl_load_file($ARGV[0], 0) or die; DynaLoader::dl_install_xsub("main::run", DynaLoader::dl_find_symbol($h, "ikona_mediaremote_run")); run();' "$PWD/Packages/IKonaKit/.build/debug/libIKonaMediaRemoteHelper.dylib"
  ```
  It prints one JSON line per change; type `toggle`, `next`, `previous` or `seek 30` and press Return.
- **Battery cards without a charger** — a Debug build launched with `IKONA_SIMULATE_BATTERY=1`
  replaces the battery with a scripted one that, every 6 s, plugs in (Charging), gets a time to full (the
  compact notice), unplugs, falls to 20 % (Low Battery) and turns on Low Power Mode:
  ```bash
  open --env IKONA_SIMULATE_BATTERY=1 path/to/Debug/iKona.app
  ```
  Release builds ignore the variable.
- **Calendar without real events** — a Debug build launched with `IKONA_SIMULATE_CALENDAR=6` uses made-up
  calendars whose next event starts in that many minutes, and asks for no permission. 6 shows the compact
  event, then the alert a minute later; 600 leaves nothing upcoming:
  ```bash
  open --env IKONA_SIMULATE_CALENDAR=6 path/to/Debug/iKona.app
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
| Display without notch / external display | The island floats 6 pt below the top, as wide as its content: about 78 pt for Music. It fades in and out without changing width, opens into a card with four equal corners and closes back to the same width. A click or hover just outside the pill does nothing; the title peek widens it for the row below |
| Plug / unplug display, change resolution                                                                                       | Island moves to the right screen                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Full-screen app, Mission Control, switching Spaces                                                                             | Opening Mission Control (or App Exposé) takes the island away at once; closing it brings the island back compact, never expanded. An app in Entire Screen full screen on the island's display collapses it into the notch with the host animation; Split View, a maximized window or Fill does not. Going from Mission Control straight into a full-screen Space does not flash the island. Hover and clicks do nothing while it is hidden. Locking the screen over a full-screen app still shows the lock icon. Never steals focus                          |
| Show Demo Activity → click → dismiss (Debug)                                                                                   | With no other activity, choose Show Demo Activity. Click the compact island to expand it, then click Dismiss; the island shows the music player until the pointer leaves, then rests behind the notch (without a notch it hides).                                                                                                                                                                                                                                                                                                                    |
| Menu bar items beside the notch while compact                                                                                  | With the demo compact, click an adjacent menu bar item; its menu opens without activating iKona.                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Light / dark mode, Reduce Motion, VoiceOver                                                                                    | Correct appearance and accessible labels                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| Settings… (⌘,) from the menu bar, with another app in front | The window opens in front on the first click, with a translucent background in light and dark mode. The sidebar lists General and Island, then On the Island (Music, Calendar, Claude), Notices (Battery, Lock Screen) and finally iKona → About. The window can be resized down to its minimum |
| Settings → iKona → About (both editions)                                                                                       | Free shows Ko-fi and offers Download when an update is available; Pro shows a thank-you line and never offers Download. Check for Updates says whether a newer release exists; with the network off it shows “Couldn’t check. Check your connection and try again.” Copy version puts the version and build on the clipboard. Open each link and check light and dark modes in English and Vietnamese. Verify the built app’s channel with `plutil -p …/Info.plist \| grep IKonaReleaseChannel`.                                                                                  |
| Settings: change options in a pane with a preview; turn its master switch, if any, off and on | The preview follows each change at once and stays put while the form scrolls. Switched off, the preview turns grey, the rows dim and the sidebar says "Off" |
| Settings: switch between panes with different previews; again with Reduce Motion on | One black outline grows or shrinks into the next preview, and its content appears once it fits. With Reduce Motion the panes cross-fade |
| Settings: take away an access a pane needs, then give it back | A banner in the pane says what does not work, with a button, and the sidebar shows an orange dot before the pane is opened. Both go away within about a second of allowing it |
| Settings: Tab to a row of picture cards, then use the arrow keys; again with VoiceOver | The choice moves with the arrows and stops at the ends. VoiceOver reads each card's name and whether it is selected |
| Menu bar icon                                                                                                                  | A disabled "Version x.y.z" line sits above Quit iKona, matching the target's version (no build number) ("Phiên bản …" in Vietnamese)                                                                                                                                                                                                                                                                                                                                                                                                                 |
| General → Open iKona when you turn on your Mac on → log out and in                                                                                  | iKona starts; off → it does not. "Requires approval" shows the note and Open Login Items… works                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Language → Tiếng Việt → Relaunch Now                                                                                           | iKona restarts with Vietnamese menus and Settings; System restores the system language                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Island → Which screen: Main display on a notched Mac with an external main display                                                  | The island moves to the external display; Automatic moves it back to the notch                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| Island → Which screen: pick an external display by name; unplug it; plug it back in | The island moves there as a pill, goes where Automatic puts it while the display is away (Settings still names it), and returns |
| Island → How it opens: Click it                                                                                                   | Hovering the empty notch or a compact island only swells it; a click expands it; leaving collapses it after a short wait (300 ms)                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Island → How it opens: Point at it → Set Wait before opening to 1.0 s, then 5.0 s                                                   | Hovering the empty notch expands it after about a second; at 5.0 s it takes about five. The slider moves in steps of half a second                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Compact island (music playing), Point at it chosen                                                                             | Resting on it opens the player after the hover delay, and leaving closes it; on the artwork the title peeks first. Passing over it opens nothing. Start music with the pointer already at rest on the notch: the island stays compact until the pointer leaves and comes back                                                                                                                                                                                                                                                                        |
| Open island: slip off its edge and come straight back; then leave for good                                                     | It stays open without a flicker the first time; the second time it closes about a third of a second after the pointer left. A battery card whose time ran out under the pointer does the same                                                                                                                                                                                                                                                                                                                                                        |
| Force Touch trackpad, finger on it: move the pointer into the notch, out, and in again (resting, compact and expanded)         | The trackpad taps once on every entry, never on leaving, and not when the pointer is back on an open island within 300 ms; with Island → Feel a tap in the trackpad off it never taps. A mouse never taps                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Compact island                                                                                                                 | Click inside the compact island over a menu bar item or app control. The island expands without activating iKona; the underlying target does not receive the click.                                                                                                                                                                                                                                                                                                                                                                                  |
| First open of each pane (General and Island) after app launch, with a delayed preferences load                                 | Each pane disables its controls until the stored values appear.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Change a General setting twice while its first save is pending                                                                 | The second change to that setting is ignored; reopening General shows the first saved value.                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Change an Island setting with a failing save                                                                                   | The controls return to the last observed preferences, not the attempted values.                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Play music in Music, Spotify and a browser tab                                                                                 | Each shows a compact island with artwork and a dancing waveform tinted by the artwork; the expanded player shows title, artist, artwork, elapsed/remaining time                                                                                                                                                                                                                                                                                                                                                                                      |
| Expanded player: play/pause, next, previous, drag the progress bar                                                             | Play/pause flips at once and paused artwork shrinks and dims; next/previous flip the artwork once, smoothly, never through "Not Playing", also on the first change after launch and going back (also in a browser, where the album art arrives late and cross-fades in), while the old title blurs out before the new one blurs in, never overlapping; dragging seeks and the player follows                                                                                                                                                         |
| Expanded player, extra button set to Shuffle, a browser playing                                                                   | No shuffle button; the output button shows the device in use (a MacBook for the built-in speakers), gray like the accessory                                                                                                                                                                                                                                                                                                                                                                                                                          |
| Expanded player, extra button set to Shuffle, with Spotify and with Music playing (a fresh install)                               | The button shows gray; its first press asks to control the player (Privacy & Security › Automation), then shuffle changes in the player and the button turns white. After Don't Allow the button hides                                                                                                                                                                                                                                                                                                                                               |
| Settings → Music → Extra button                                                                                            | Offers None and Shuffle only; no repeat button shows in the player                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Change shuffle inside Spotify or Music while iKona's player is open                                                            | iKona's button follows within about a second                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Quit Spotify and Music, open iKona's player                                                                                    | Neither app launches                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| Expanded player: press and release the title, with Spotify, Music and a browser playing (also with the player's window closed) | The title shrinks a little and dims while pressed; the playing app comes to the front and shows its window. Clicking the artist does nothing                                                                                                                                                                                                                                                                                                                                                                                                         |
| Expanded player: move the pointer over each control, then sweep it quickly across the row and off it                           | A faint rounded square shows behind the button under the pointer and follows it from button to button; after the quick sweep no square stays behind                                                                                                                                                                                                                                                                                                                                                                                                  |
| Music playing, island compact: point at the artwork                                                                            | Right away the island widens a little and grows down, without swelling, with "♪ title ∙ artist" (no album); a short line slides from the left into the centre, a long one scrolls; moving off the artwork shrinks it back                                                                                                                                                                                                                                                                                                                            |
| Music playing, island compact: rest the pointer on the waveform, then click                                                    | The waveform becomes a pause button; the click pauses without expanding the island; moving away shows the waveform again. Left there, with Point at it chosen, the pointer opens the player after the hover delay                                                                                                                                                                                                                                                                                                                                    |
| Next track while compact (also in a browser)                                                                                   | The island stays compact, the artwork flips once and the island peeks at the new track for the duration set in Settings → Music (2 s by default), or until a long title ∙ artist has scrolled to its end (then about 0.5 s more); with "Also when the song changes" off it does not                                                                                                                                                                                                                                                                      |
| Music paused and the island resting (also right after launching iKona), then play                                              | The black outline widens from the notch to the compact island in one piece and the artwork and waveform sharpen in; resuming the same track does not peek                                                                                                                                                                                                                                                                                                                                                                                            |
| Settings → Music → Bars move with the music, then play in Music, Spotify, Safari and Chrome                                  | The first play asks to allow System Audio Recording; after Allow the bars follow the sound and a purple dot shows. Pause, or switching the setting off, ends the dot at once                                                                                                                                                                                                                                                                                                                                                                         |
| The same, after Don't Allow                                                                                                    | The bars keep their usual motion; nothing else changes                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| The same, while switching the output device (speakers, AirPods), locking the screen and unlocking                              | The bars follow the sound again after each switch and unlock; no dot while locked                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Settings → Music → Show the song name when you point at the cover, off                                                                                              | Neither the artwork nor a new track peeks; the other two options are dimmed                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| Settings → Music → Allow… (Accessibility)                                                                                      | The system prompt appears and System Settings opens on Accessibility; switching iKona on removes the banner within about a second. A re-signed debug build may need access granted again                                                                                                                                                                                                                                                                                                                                                   |
| Music playing, island compact: press ⏭, then ⏮ in another app                                                                  | Classic springs an ear out of the compact row on that side, then opens the track peek about 0.25 s later; the title row keeps its width under the notch, and the ear closes with the peek. Droplet pops out on that side on a sticky thread that snaps, rests apart for about 1.5 s, then sticks back and slides straight in. Try both sides in the top-attached Music preview. The player still skips and, with Droplet, the track peek keeps its timing. Repeat quickly; the latest press owns the hold. Reduce Motion fades the droplet in place. |
| Settings → Music → Show when you press ⏮ or ⏭, off                                                                                         | ⏮/⏭ still skip tracks without a badge; the Accessibility banner is gone                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| Quit the player                                                                                                                | The island shrinks behind the notch about 3 s later                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| Nothing playing, hover the notch                                                                                               | The island opens on the player: the paused track, or "Not Playing" with a note placeholder; leaving shrinks it back behind the notch. Without a notch nothing appears                                                                                                                                                                                                                                                                                                                                                                                |
| Open and close the island repeatedly                                                                                           | The outline overshoots on open and settles without bounce on close; content trails the outline and never spills outside it                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Quit iKona                                                                                                                     | Music playback and island close cleanly                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| Music playing, island compact, `top -pid $(pgrep -x iKona)` and the perl helper                                                | Record CPU; the helper should sit near 0 % between track changes (notification-driven, no polling)                                                                                                                                                                                                                                                                                                                                                                                                                                                   |

### Battery card

| Action                                                                               | Expected                                                                                                                                                                                                            |
| ------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Launch on battery, on the adapter and with Low Power Mode on                         | No card at launch.                                                                                                                                                                                                  |
| Plug in the charger                                                                  | The card opens by itself: "N% Battery" over "… until full", "Calculating…", "Fully charged" or "Power connected" (macOS can take a minute to start charging), and a green battery filled to the level with a bolt over it. It leaves after Settings › Battery › Stays on screen for (2 s by default).    |
| Plug in and wait for macOS to have a time to full (a minute or two)                  | Once per plug, a compact notice for the same time: the battery with its bolt and percentage on the left, the time on the right. A click, or resting the pointer on it, opens the charging card. If the charging card is still up, its line updates and no notice follows. |
| Unplug while the compact notice shows                                                | It leaves at once.                                                                                                                                                                                                  |
| Unplug while the charging card shows                                                 | The card stays and its line changes to "… remaining" or "Calculating…".                                                                                                                                             |
| Unplug the charger above the Low Battery threshold, with no card showing             | Nothing.                                                                                                                                                                                                            |
| Fall to the threshold on battery (or set the threshold above the level, then unplug) | A red card, "N% Battery" over "Click to open Battery settings", with a ring pulsing around the fill and the alert sound if on; once per crossing.                                                                   |
| Low Battery card with Stays on screen for at 0.5 s, then at 5 s                                 | It stays 6 s both times. It stays at least 6 s and the setting tops out at 5 s, so today it is always 6 s.                                                                                                             |
| Turn on Low Power Mode in System Settings › Battery                                  | A card with a solid amber capsule and a black battery: "N% Battery" over "Low Power Mode enabled".                                                                                                                  |
| Move the pointer off the card before its time ends                                   | The card stays open until its time ends.                                                                                                                                                                            |
| Keep the pointer on the card past its time                                           | The card stays until the pointer leaves.                                                                                                                                                                            |
| Click the battery in its capsule, on each of the three cards                         | System Settings opens on Battery and the card closes.                                                                                                                                                               |
| Click the card outside the capsule                                                   | Nothing happens; the card has no close button.                                                                                                                                                                      |
| Plug in while Music is compact, then while it is expanded                            | The card takes the island and Music waits in a droplet beside it. Afterwards compact Music returns compact; expanded Music reopens unless the pointer moved off the island, and is compact if it did.               |
| Rest the pointer low on expanded Music, plug in, keep still; then move it away       | The smaller card shrinks away from the pointer, Music still reopens afterwards, and it collapses once the pointer moves off it.                                                                                     |
| With Claude Usage kept on the island and showing, plug in | Its usage waits in the droplet and returns afterwards. |
| Click the droplet while a card shows                                                 | The card closes at once. A pinned card returns pinned and compact Music compact; an unpinned open card returns compact, because the pointer is on the droplet, not the island.                                      |
| Plug in with nothing else on the island                                      | No droplet; after the card the island rests as before.                                                                                                                                                              |
| Settings › Battery › off while a card shows                                          | The card leaves at once; later changes show nothing.                                                                                                                                                                |
| Display without a notch                                                              | The card's content is centred and nothing is clipped.                                                                                                                                                               |
| Vietnamese                                                                           | "Pin N%", "Pin còn N%", "Bấm để mở cài đặt Pin" and "Đã bật Nguồn điện thấp" fit.                                                                                                                                   |
| Reduce Motion                                                                        | The low battery card has no pulsing ring; its red colours and "Click to open Battery settings" remain.                                                                                                              |
| VoiceOver, on each of the three cards                                                | The text reads as one sentence, "Charging, N percent", "Low battery, N percent" or "Low Power Mode, N percent", and the charging card adds its line as the value; the capsule is a button, "Open Battery settings". |

### Calendar

| Action | Expected |
| ------ | -------- |
| Open the island, scroll with two fingers up, then down | The island stretches with the fingers, taps once when far enough, and switches on release. The same again goes back. |
| Release halfway, or pull and come back before releasing | It bounces back; the content stays. |
| Flick and let the scroll run on | One switch at most. |
| Turn a mouse wheel one notch, then two quickly | One notch only bounces; two switch. |
| Press the wheel over the open island, twice; also over the arrows and the event | It switches to the calendar and back, without stretching. Over a compact island nothing happens. |
| Close the island on the calendar, then open it | It opens on its usual content. |
| First press of Allow; then deny it in System Settings | macOS asks once with iKona's reason. When denied, the page offers System Settings. |
| Add, move and delete an event in Calendar | The page, the compact event and the alert follow. |
| An event within the hour, nothing playing; then play music | The date and minutes left beside the notch, its name on hover; music takes over. |
| Five minutes before an event, with and without a call link | A card opens by itself, over the calendar too. Join opens the call; without a link there is no Join. |
| Pick another day and open its list, then let an alert pass over the page | The page comes back on that day with the list open. Close it, wait a second and open it again: today, list closed. |
| Click the event of a day with one event | Calendar opens on it. |
| Click the event of a day with several ("+N") | The card grows upwards into the day's list and the date folds into the line above. A click on a row opens that event in Calendar; the arrow folds the list. |
| Click the event and the arrow quickly in turn | The card goes on from its current height; the last click wins. |
| A list of five events or more, scrolled with two fingers | Only the list scrolls, the page stays; at the list's end a new scroll pulls the page. Today's list opens at the next event; finished ones are dimmed. |
| With the list open, pick a day with several events, then one with one or none | The list stays open for the first; the others show the card or "No events". |
| A day with several events, with only an all-day one, and with none | One event in the card and "+N" for the rest: today the ongoing or next one, then the all-day one, then "Done for today"; another day its first; "No events" on an empty day. |
| Keep the page open for a minute, and until an event is 15 minutes away or over | Only the changed digits roll. An event 15 minutes away takes over from an ongoing one; the next one replaces one that ended, and only the card's colour and text change. |
| Press the arrows, once and quickly; press the red dot | The button gives way. The month slides the way of the step, the day on the right rises into the next, and two months are never readable at once. |
| Pick another day | Its number gives way, the mark grows in place on it, and on the right the date rises into the next while the card stays put and changes its colour and text. |
| Rest the pointer on an arrow, a day and the event | A faint shape shows behind each. |
| Pick a day or another month, or open the list, close, open the calendar again | The grid and the day on the right are both on today at once, without moving, and the list is closed. |
| Settings › Calendar: each switch, the time, a calendar, off | The island follows at once; off means scrolling does nothing. |
| Reduce Motion | No stretch; the content fades. The list opens to its height at once. The tap stays. |
| Vietnamese, and a 12-hour clock | Times, day names and buttons fit. |

### Claude Usage

Launch the app from Finder: started from a terminal inside Claude Code it inherits that session's environment and may
show the API badge instead of the limits.

| Action | Expected |
| --- | --- |
| Settings → Claude → on, leave **Keep on the island** off, then use Claude Code | Nothing shows on the island, no alert appears, and `pgrep -fl "/usage"` finds nothing until the usage is opened |
| Settings → Claude → **Keep on the island** on, then use Claude Code (signed in with a subscription) | Within a few seconds the island shows the mascot and a ring that matches the highest line of `claude -p "/usage"` (blue, yellow from 75 %, red from 90 %, "!" at 100 %); clicking it names the plan and lists every limit with its reset time |
| Menu bar → Show Claude Usage | The island opens on the usage, also while Claude Code is idle; without interaction it leaves after 15 s. Hover either icon for longer than 15 s, switch icons, then move down to the preview line: usage stays until the pointer leaves the island |
| With Claude Usage enabled, press ⌃⌥⌘U from another app | Claude Usage opens just as it does from the menu, without taking focus. Turn the widget off and repeat: the shortcut no longer opens it. |
| Click the refresh button on the Claude Usage card | A spinner replaces it while Claude Code runs, then the bars update, even right after the last reading |
| Show Claude Usage with a cost-only CLI report | Both compact hover targets explain the API badge; the expanded card offers View costs instead of percentages. Refreshing with subscription limits restores the bars. |
| With Claude Usage pinned, leave Claude Code idle for 10 minutes | The usage leaves the island; `top` shows 0.0 % CPU for iKona and `pgrep -fl "/usage"` finds nothing |
| Turn **Keep on the island** off while the usage is on the island | The usage leaves the island at once; a card opened with ⌃⌥⌘U stays |
| Settings → Claude → off | The usage leaves the island at once and the menu item disappears |
| Open Claude Usage with the network off | The bundled SVG appears while artwork loads. Still, Waving, Dancing and Typing all come from the app itself. |
| Leave compact Claude Usage visible and unhovered for up to 60 s | Clawd waits a random 15–60 s, waves once, then goes still and chooses a new wait. Hovering on the mascot interrupts the wave with Typing; leaving hover restarts the wait. |
| Open expanded Claude Usage, then click the mascot | Clawd dances immediately on opening and again on click. With Reduce Motion on, the mascot stays still in both modes. |
| Point at the mascot, then at the ring, with Point at it chosen | The island does not open: the mascot and the ring grow together like Music’s artwork, Clawd types and a line says what is left and when it resets; under the ring the fullest limit shows with its bar and percentage. Resting on the notch still opens the card, and so does a click |
| Claude Usage pinned and showing, pointer outside, then play music | Watch both compact icons fade as the sides retract, then Music appear as the sides reopen. On a notched screen the sides meet the camera housing; on a floating display a small black shape stays visible throughout. Check the reverse when usage returns. Changing tracks does not close the sides. Reduce Motion cross-fades instead. |
| Show Claude Usage on a display without a notch | The pill is as wide as the mascot and ring need, with a clear gap between them, and nothing is cut off. |

### Monitor

The app does not use Monitor for now; run these again when it comes back. They are manual checks, not recorded passes. See [Monitor measurements](design/verification.md#monitor) for the sampled results.
Start with another app focused where applicable, and do not quit an instance Xcode is debugging.

| Action                                                                                                                                                                                                                                                                                                                          | Expected                                                                                                                                                                                                                                                                                                                                    |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| With the island idle, then with Music expanded, choose Monitor from the menu and repeat using Control–Option–Command–M. Try with the pointer already over the island.                                                                                                                                                           | No idle Monitor badge. Monitor opens compact with a charge value or unavailable marker, without taking focus or interrupting playback. A second shortcut press dismisses it. If the shortcut is unavailable, the menu still works.                                                                                                          |
| Capture cold entry and dismissal, including the detached badges. Repeat with Reduce Motion.                                                                                                                                                                                                                                     | RAM appears first, then CPU extends from RAM. Settled order is CPU · RAM · Island; CPU returns first. Reduce Motion fades the badges in place. Badges never take clicks. Where the full chain cannot fit, neither badge draws; VoiceOver still reports the values.                                                                          |
| With Settings → Island → How it opens set to **Point at it**, enter the compact body from outside, wait for the hover delay, then leave. Try again with hover expansion off.                                                                                                                                                                                     | A fresh hover opens the overview without taking focus, and leaving collapses it. With hover expansion off, the overview still opens on click.                                                                                                                                                                                               |
| Click the opaque compact side extension; compare a click inside the base body. Separately, click the header of a hover-opened overview.                                                                                                                                                                                         | Each deliberate open or pin keeps the overview open on pointer exit. A detail button changes the page, not the pin state. Navigate to a metric and Back by keyboard after pinning; confirm focus is released on dismissal or replacement.                                                                                                   |
| Open CPU, memory, storage, battery and network details, then choose Back from each.                                                                                                                                                                                                                                             | The same body size is used throughout; readings keep updating and controls stay reachable. CPU utilization and network rates need two valid samples; a measured zero is distinct from an unavailable reading.                                                                                                                               |
| Compare the same idle and moderately active periods with Activity Monitor. Cross-check installed RAM, startup-volume capacity and battery/adapter state against the system. Try a Mac without a reported battery and a setup without an eligible active network interface.                                                      | CPU and throughput follow Activity Monitor approximately, not sample for sample. Used memory is labeled as an estimate and need not match Activity Monitor exactly. Compare the same volume and units; reclaimable space may be counted differently. Missing battery or network readings show an unavailable marker, not a false zero.         |
| Collapse and reopen within one session, then trigger a higher-priority notice or concealment. Dismiss Monitor while Music is also present. Verify the lock-screen path manually.                                                                                                                                                | CPU history survives collapse; network needs a fresh baseline on reopen. Monitor stops sampling on replacement, concealment or lock, even if the lock indicator is off; returning starts a fresh session. Dismissal restores still-active Music compact. No Monitor text, chart or badges appear on the lock screen.                                                                 |
| With Monitor closed, inspect Energy and confirm that Monitor makes no metric sampling calls. Repeat after replacement and concealment.                                                                                                                                                                                          | No background Monitor sampling. Check calls with the deterministic source doubles as well; appearance alone cannot prove cancellation.                                                                                                                                                                                                      |
| Repeat on a floating display and in English and Vietnamese, with VoiceOver and Reduce Motion. Test an opaque extension point and a transparent corner outside the base row.                                                                                                                                                     | All controls remain reachable. VoiceOver reads metric names and values, including in compact mode. Opaque extensions accept clicks; transparent corners and outside clicks pass through. The badges fit or are omitted together.                                                                                                            |
| On the notched display, capture compact → expanded → compact and activity swaps in both modes, with and without Reduce Motion. Replace the wide unpinned overview with a narrower activity while the pointer rests over the outgoing-only area. Change displays while expanded, and try a cold Default opening and rapid swaps. | Check the widest sampled/overshoot frames against the [clearance rules](design/geometry.md#rules). Hit testing follows the drawn body; a stationary pointer does not collapse the narrower replacement, but actual movement out does. Check outgoing pixels, outline/backdrop alignment and release of the extra panel reserve after the transition. |

For cold compact Monitor use `--extent-leading 42 --extent-trailing 37` with the
[clearance script](design/verification.md#verification). Capture the full panel separately for badge travel and the
full body for expanded size; neither is proved by a notch crop. Record the display, transition phases
actually captured, and minimum gaps. An injected event with uncertain timing or delivery is not proof
of physical shortcut, click, hover, or pinning behavior.

### Lock screen

Lock with ⌃⌘Q (or the Apple menu) and unlock with Touch ID or the password.

| Action                                                        | Expected                                                                                                                                                                                                                |
| ------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Lock the screen | The island stays put at the top while the lock screen comes in (it does not zoom or slide with the wallpaper), opens out of the notch and shows a closed lock 5 pt from the notch; the notch stays clear. One padlock click is heard. Hovering or clicking the island does nothing. |
| Unlock | The shackle swings open away from the notch, with a sound; about a second later the lock fades, the island closes onto the notch and stays hidden, or Music opens from the notch if it was playing. The lock never flashes on the desktop. |
| Lock while Music is compact, and while the island is expanded | The lock replaces Music; an expanded island closes to the compact lock. Music returns compact after unlocking.                                                                                                                  |
| Unlock, then lock again within a second, and again while the island is closing | The lock closes again and stays; a closing island reopens from its current width without a jump. |
| Settings → Lock Screen: turn the toggle off, then lock        | No lock icon. After turning it back on, the next lock shows it again.                                                                                                                                                   |
| Lock and unlock with Reduce Motion on | The island fades in and out in place and the lock changes without the swing. The sounds still play. |
| Settings → Lock Screen: turn the sound toggle off, then lock and unlock | The lock behaves the same, without sound. |
| Launch iKona while the screen is already locked | The lock shows without a sound. |
| Lock on a notched display and on a floating display           | The lock shows on the island's screen in both layouts.                                                                                                                                                                  |
| Unlock, then switch desktops and enter a full-screen app      | The island still appears on every desktop as before locking.                                                                                                                                                            |

## Release

Releases are signed with a self-signed certificate and packaged as a DMG until the app is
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

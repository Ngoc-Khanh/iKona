# Island Design

How island content looks and moves: geometry around the notch, sizes, type, colour, motion, and the
checks that prove a change is right. **Read this before writing or reviewing any island UI**, and finish
every island UI change with [Verification](#verification).

[CONVENTIONS.md](CONVENTIONS.md#island-feature-design) says who owns what (the host owns the outline,
transitions and room; a feature supplies content through `IslandContentProvider`). This file gives the
numbers and the checks. Values come from the code (`IslandMetrics`, `IslandRootView`, `IslandAnimation`)
and from measurements on a 14" MacBook Pro (screen 1800 pt wide, notch x 790–1010, 220 × 38 pt).

Contents:

1. [Geometry](#geometry)
2. [Sizes and type](#sizes-and-type)
3. [Colour](#colour)
4. [Motion](#motion)
5. [Pitfalls](#pitfalls)
6. [Verification](#verification)

## Geometry

### Compact island

```
 ◀──────────────────────────── compact island ────────────────────────────▶
 ┌───┬────────────────┬──────────────────────────────┬────────────────┬───┐
 │ 7 │  leading  31   │         notch  (220)         │  trailing  31  │ 7 │  38 pt high
 └───┴────────────────┴──────────────────────────────┴────────────────┴───┘
 ◀────── 38 ────────▶                                ◀────── 38 ────────▶
```

- The notch comes from `NSScreen.auxiliaryTopLeftArea`/`auxiliaryTopRightArea`; its height is
  `safeAreaInsets.top`. The compact island is the notch plus `IslandMetrics.compactSideWidth` (38 pt) on
  each side, at the notch's height. Without a notch the island floats: 200 × 32 pt, 6 pt below the top.
- Each side box is `(compact width − notch width) / 2`. The host pads 7 pt (`compactInset`) at the outer
  edge, leaving **31 pt** for content, and centres the content in it both ways. Centre y = notch height / 2.
- Compact corners: top 6, bottom 10 (18 once the island opens room below). Do not draw your own outline.

### Rules

1. **Notch clearance.** No visible pixel of compact content comes closer than **4 pt** to a notch edge in
   any frame: at rest, at a spring's overshoot, mid-flip, while scaled for a peek, or while blurring in.
   Aim for 5 pt or more at rest. The notch hides what is under it on this Mac, but a floating layout,
   screenshots and other Macs show it.
2. **Nothing under the notch.** Content never crosses the notch edge, even for one frame.
3. **Need more width? Ask for it.** Content wider than 31 pt declares room with
   `compactEntryExtent(for:)` (from the first frame) or `islandCompactExtent(_:)` (a peek). The host grows
   the island outward and keeps the notch centred. A feature may request at most **120 pt per side**;
   the host clamps the extent for rendering and hover tracking. Draw only inside the side box plus the room you asked
   for; an `.offset` into that room is fine, an offset towards the notch is not.
4. **Empty sides keep their place.** Return `AnyView(EmptyView())` for an unused side. The host wraps each
   side in a `ZStack`, so the box keeps its 38 pt; never rely on a side collapsing.
5. **The widest frame counts.** A shape that flips, scales or overshoots is measured at its widest. Pick
   the anchor so growth goes away from the notch, or shrink the shape until the widest frame passes.

### Expanded island

- Size: notch + 160 × 140 pt, at least 340 × 176 (`IslandMetrics`). Corners: top 16, bottom 32.
- The host places expanded content below the notch (top inset = compact height) unless the provider sets
  `expandedContentSurroundsNotch`. Content that surrounds the notch (Music) keeps 18 pt margins.
- More room for expanded content is a host change; see [CONVENTIONS.md](CONVENTIONS.md#island-feature-design).
  Content may ask for a smaller expanded island with `expandedExtent(for:)`, measured from the compact
  island; the host clamps it between the compact and the standard expanded size, and the window's hit
  region and backdrop follow.
- Expanded uses a single system backdrop. Default softens the background beside and below the black
  body, fading out over 24 pt. Any other appearance draws only inside the outline, and an edge
  treatment fades with body height: flat up to 100 pt, rising evenly to full strength at 160 pt. This keeps
  a short body from drawing the menu bar's lower edge as a second ring inside it. A highlight keeps a
  floor of 0.02 to prevent stray pixels down the body's sides. Default fades across the 6 pt gap
  above the body on a floating display. The backdrop stays within the existing panel bounds and adds
  no interactive area. It is absent at rest while hidden or compact,
  and always absent while locked or with Reduce Transparency on.

## Sizes and type

All sizes in points. Use these before inventing a new size; if a new one is needed, add it here.

### Compact

| Role                       | Size                                           | Examples                                                                                           |
| -------------------------- | ---------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| Leading artwork            | 20 × 20, radius 5                              | Music artwork                                                                                      |
| Leading glyph              | 13–16 tall, ≤ 21 wide (5 pt from the notch)    | Lock 10 × 13.2, speaker 13.5 bold                                                                  |
| Trailing indicator         | 14–16 tall (Battery: 11 tall)                  | Waveform 5 bars × 2 wide, 1.5 apart, 14 tall; battery glyph 21 × 11 body + 1.5 × 4 cap (23.5 wide) |
| Label beside a glyph       | 12 semibold                                    | "Charging", "Low Power Mode"                                                                       |
| Value                      | 12 semibold, monospaced digits, white 0.8–0.85 | Battery percentage                                                                                 |
| Tiny badge                 | 10 semibold rounded, white 0.85                | A short tag beside a value                                                                         |
| Level bar                  | Capsule, 5 high                                | A level HUD                                                                                        |
| Peek row (`compactBottom`) | 44 below, 13 semibold, white 0.675, 8 inset    | Music                                                                                              |

SF Symbols and drawn glyphs sit at 12–13.5 pt with `.semibold` or `.bold`, so they read at a glance
beside the notch. A glyph drawn to match a target symbol keeps that symbol's point size and weight
(the lock matches a 13.5 pt medium padlock: body 10 × 8 radius 1.6, shackle 7.3 wide, 1.3 stroke).

### Expanded

| Role               | Value                                                                                                                                                                                                           |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Insets             | 18 horizontal; 8 vertical for status cards, 12 for HUDs                                                                                                                                                         |
| Primary text       | 13–14 semibold (Music title 13.5 semibold)                                                                                                                                                                      |
| Secondary text     | 11–12 regular or medium, white 0.5–0.72                                                                                                                                                                         |
| Row spacing        | 7–10                                                                                                                                                                                                            |
| Level and progress | Capsule: 5 high (HUD), 4 (peek), 6 → 9 while dragging (Music progress)                                                                                                                                          |
| Small icon button  | 11 semibold symbol in an 18 × 18 frame                                                                                                                                                                          |
| Content-sized card | 58 below, 24 each side (344 × 96 here), 16 inset; 12 semibold status over 15 bold name. Battery: 34 × 17 glyph body, 37.5 wide with the gap and cap; notice over the state line, percentage 15 bold in the tint |

For a status card, follow the Battery card: lead with the primary information and give secondary text
less emphasis. A player or chart may arrange things differently, but keep the same hierarchy.

## Colour

- The island body is pure black by default. Content is white, with emphasis set by opacity:

  | Use                               | White opacity |
  | --------------------------------- | ------------- |
  | Primary content, icons            | 1.0           |
  | Values, names                     | 0.8–0.85      |
  | Secondary text                    | 0.65–0.72     |
  | Tertiary text, paused or disabled | 0.5–0.6       |
  | Tracks, tiles                     | 0.12–0.25     |

- **Expanded appearance** affects the expanded body and its transition. Default uses an opaque black
  body; any other appearance keeps the host's outline and content geometry. The body stays opaque until
  the backdrop is ready and whenever it is unavailable, including on the lock screen or with Reduce
  Transparency on.
- A feature's accent colours stay inside the feature (battery green / red / yellow for charging / low
  battery / Low Power Mode). The charging battery glyph fills the full height of its rounded body over a
  25% green track, with a 40% green cap. Other battery notices keep the gray outline and cap. Only the host
  controls the island body.

## Motion

### Owned by the host (`IslandAnimation`)

| Motion                      | Animation                                                                                                                                             |
| --------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Expand                      | spring 0.45 s, bounce 0.4                                                                                                                             |
| Collapse, hide              | spring 0.4 s, bounce 0                                                                                                                                |
| Activity swap while compact | close onto the notch, spring 0.3 s; reopen, spring 0.6 s, bounce 0.12                                                                                 |
| Content swap                | in: blur 8, rise 12, ease-out 0.3 s after 0.06 s; out: blur 5.6, up 12, ease-in 0.225 s                                                               |
| Content reveal              | spring 0.3 s after 0.06 s; leave with ease-out 0.15 s                                                                                                 |
| Extra room (extent)         | grow spring 0.3 s, bounce 0.2; shrink 0.35 s; sideways 0.45 s                                                                                         |
| Hover                       | scale up to 1.09 × 1.15 from the top edge; width is capped by the reserved compact room; spring 0.35 s                                                |
| Reduce Motion               | ease-in-out 0.2 s for all of the above                                                                                                                |
| Content steps               | first after 0.1 s, then 0.05 s apart; from blur 4, scale 0.4 from the edge beside the notch, fade; spring 0.4 s, bounce 0.25; none with Reduce Motion |

The outline, body tint, inner rim and native backdrop share one animation sample. The backdrop follows
the rendered body's width, height and offset, including a one-sided peek or hover scale, instead of
growing on a separate path from the base compact size. It is removed once the closing material
reaches zero, or immediately when transparency is unavailable. Reduce Motion uses the same short
ease-in-out as the outline, with no separate reveal delay.

A feature never animates its own entrance, exit or size, and never replays the host's entrance for a
value change. To bring its pieces in one after another, it gives each its place with
`islandEntranceStep(_:)` (step 0 first); the host owns the timing and plays the steps once per
activity, the first time its compact content is on screen. Reduce Motion skips them.

### Inside a feature

- Animate meaning only: a state flip (play/pause, mute, lock/unlock), a level, a peek.
- Use a short spring scoped to the value: `.animation(_, value:)`, 0.25–0.5 s, bounce 0–0.3. Examples:
  play/pause 0.25 s; speaker 0.3 s; peek 0.35 s bounce 0.2; lock swing 0.5 s bounce 0.3.
- Reduce Motion: read `accessibilityReduceMotion` and pass `nil` (or a 0.2 s ease) so the end state
  appears without movement. The state must still be readable without the motion.
- Endless loops (waveform, scrolling titles, looping video) stop while `isIslandContentVisible` is false. A loop may hand its
  drawing to Core Animation through the exception in [CONVENTIONS.md](CONVENTIONS.md#presentation).
- A looping video (`LoopingVideo`) is paused while its content is hidden and shows a still frame
  (`.still(at:)`) with Reduce Motion.
- A meter shown for a new reading (the battery glyph) fills from empty the first time its content
  is on screen: `IslandAnimation.meterFill`, spring 0.9 s after 0.25 s. Reduce Motion shows the reading
  at once.
- A compact island that is leaving (closing, or handing off to another widget) while an adornment is
  out stays compact until the adornment's exit has finished, then closes or hands off. Opening never
  waits; the wait is capped at 1.5 s.
- Music's Classic skip feedback (the default) springs a 36 pt ear out of the key's side, as tall as the
  compact row only (`.spring(duration: 0.45, bounce: 0.3)` out, no bounce back in): its outer top flares
  like the island and its outer bottom is rounded 10 pt. The row below keeps its width, so with the track
  peek open the island reads as one block (ears beside the notch, title under it), joined by an 8 pt
  concave fillet. The host cuts the adornment out of the body so the two never overlap. Droplet uses
  a shared mask for the compact edge and a roughly 36 pt black badge with an 11 pt white symbol
  (`IslandDropletView` in `DesignSystem/`).
  Both styles show a press for 2.04 s. Droplet follows the designed timing: the badge rests about
  6 pt apart from the island and is sticky only while it moves, like two drops pulling apart. A lump
  pops out fast along the centre line, its neck stretches to a thread of about 4 pt as it crests about
  6 pt past its resting place (0.25 s), the thread snaps by 0.31 s, and the detached badge springs back
  to rest by 0.54 s. The symbol fades in while the neck thins. The badge then rests still for about
  1.5 s. On exit (0.46 s), the detached badge gathers in place for 0.15 s (shrinking slightly and
  dimming its symbol), a thick neck sticks it back to the side of the island (0.28 s), and it slides
  straight into the body. It stays a level circle, only shrinks while sliding, and never drops, spreads
  or fades outside the island. Reduce Motion fades the detached badge in place over 0.2 s. The track
  peek keeps its own timing with Droplet. With Classic, a press while a track plays opens the peek
  0.25 s after the ear starts, even when the new song arrives sooner, so the ear leads and the title row
  follows; a peek already open stays. The glyph stays beside the notch, holds while the peek is open and
  closes with it.
- Music's compact artwork grows 1.4× from 20 to 28 pt, matching the scale of other compact peeks, whenever the
  quick peek is open, whether a hover or a new track opened it. It grows toward the outside of the
  island, keeping the edge nearest the notch fixed, and only while the peek's 11 pt side room is open.
- An overshoot counts toward notch clearance ([rule 1](#rules)).

### Cost

The island is always on, so its motion must be cheap. These rules come from CPU and memory measurements
of the running app:

- Do not drive a long-running loop from SwiftUI. Give it to Core Animation (`WaveformBars`,
  `ScrollingStrip`, `LoopingVideo`).
- Do not use a `TimelineView` for a value that changes a few times a second: it keeps the display link
  running and lays the window out on every screen refresh. Redraw from a sleeping task, as
  `MusicProgressBar` does, and end it while paused or hidden. A short transition such as the Droplet may
  use one that is paused at rest.
- Do not fill or stroke the island outline with a gradient. Draw a plain gradient and clip it with the
  outline, as `IslandBackground` does.
- Do not join paths on every animation frame; build the outline as one contour, as `IslandShape` does.

## Pitfalls

Mistakes made before, so they are not made again:

- **A side that collapses.** Padding and frames on `AnyView(EmptyView())` take no space, so an empty
  trailing side once shrank the row by 38 pt and pushed the lock under the notch. The host now wraps each
  side in a `ZStack`; keep it.
- **Growth towards the notch.** A leading shape that flips or scales about its trailing edge grows towards
  the notch. Measure the widest frame, including overshoot.
- **Growing without room.** A peek that scales content up must happen only while the room it grows into
  is open. An icon once scaled on every hover, even when no line opened below, and came within
  4 pt of the notch.
- **Measuring the wrong state.** A screenshot of paused artwork (scaled down) gave wrong sizes. Measure
  the same state you are matching, and check numbers against the code or the implementation.
- **Matching a target glyph by eye.** Render the target glyph at its real point size and weight, compare
  pixel overlap with ours, and adjust our own drawing. Use original assets only.
- **Trusting previews.** A preview has no notch, no host transitions and no lock screen. Run the app.

## Verification

Do all of this before reporting island UI work as done, and put the measured numbers in the pull request.

1. Build and run the app (not only previews). Do not quit an instance that Xcode is debugging.
2. Bring up each state the change touches: compact, a peek, expanded, a swap with another activity while
   compact and while expanded, and the same with Reduce Motion on.
3. Measure clearance in each state while it animates:

   ```bash
   swift scripts/island-clearance.swift --frames 20 --interval-ms 30
   ```

   It captures the compact island, reports the content's x range on each side and its gap to the notch,
   saves the frames, and exits 1 if any frame breaks [rule 1 or 2](#rules) or no frame shows content. Start it just before
   triggering the state. Pass `--extent-leading`/`--extent-trailing` when the content asks for room;
   `--analyze DIR` measures saved frames again. The terminal needs Screen Recording permission.

   The script measures pixels, not who drew them: before trusting a failure, open the flagged frame and
   make sure the pixels are the island's (a system glow or another app's overlay can sit under the notch).

4. Open the saved frames zoomed in: check the vertical centre (notch height / 2 ± 0.5 pt), sizes against
   [Sizes and type](#sizes-and-type), and the design being matched, if there is one.
5. Check the floating layout (a display without a notch) by eye.
6. With a high-contrast pattern behind the expanded island, check that the Default appearance softens
   detail near the body and is sharp again beyond its 24 pt feather, and that any other appearance draws
   nothing outside the outline and keeps the content legible. Check that no halo appears in compact,
   hidden or locked states, and that it disappears with Reduce Transparency on.
7. Walk the feature's rows in the [manual test matrix](DEVELOPMENT.md#manual-test-matrix-island-milestones).

### Measured

Measured with the script; add a row when you measure a feature. A ✘ row breaks a rule and needs a fix.

| Feature     | State                                | Content x (pt)                | Gap to the notch                                                      |
| ----------- | ------------------------------------ | ----------------------------- | --------------------------------------------------------------------- |
| Lock screen | locked                               | 769.5–779.5                   | 10.5                                                                  |
| Lock screen | unlocking (spring overshoot)         | 769.5–785.5                   | 4.5 (5.0 at rest)                                                     |
| Music       | artwork hover peek, cover 1.4×       | 751–779                       | 11.0 at full size; no pixels under the notch                          |
| Music       | new-track peek, cover 1.4×           | 751–779 (lit 0.08)            | 11.0 at full size, 10.0 on the spring overshoot; none under the notch |
| Music       | expanded, playing, no artwork image  | –784 (artwork tile)           | 6.0 leading, measured with `--lit 0.1`; no pixels under the notch     |
| Music       | opening and closing (60 frames)      | –784.5 (artwork tile)         | 5.5 minimum, measured with `--lit 0.1`; no pixels under the notch     |
| Music       | swap with another activity, compact  | 70 frames                     | 4.0 minimum, 5.0 with Reduce Motion (`--lit 0.1`)                     |
| Music       | swap with another activity, expanded | 70 frames                     | 6.0 minimum, also with Reduce Motion (`--lit 0.1`)                    |
| Music       | expanded, opening, Reduce Motion     | 70 frames each                | 6.0 minimum (`--lit 0.1`)                                             |
| Battery     | Charging compact                     | 707.9–778.9 and 1034.1–1090.5 | 11.1 minimum                                                          |
| Battery     | Low Battery compact                  | 690.0–779.9 and 1034.1–1090.5 | 10.1 minimum                                                          |
| Battery     | Low Power Mode compact               | 661.0–779.9 and 1034.1–1090.5 | 10.1 minimum                                                          |

Music rows: measured on 2026-12-17 in a copy of the app that opened, closed and swapped the island through
its use cases. `--lit 0.1` also counts dim content such as the empty artwork tile, so in the expanded swap it
also catches the blurred halo of the leaving title under the notch; the default level does not.

Battery rows: measured on 2026-12-16 with `scripts/island-clearance.swift`, using simulated battery on the
built-in display (notch ≈790–1011.5 pt). The solid charging glyph was rechecked with simulated charging
and a compact activity swap in 20 frames: 11.1 pt minimum clearance, with no pixels under the notch
(x 790–1010 pt).

User-confirmed live checks: the Low Power Mode notice is not clipped on hover; the expanded card
shows the level and collapses; menu-bar clicks beside the compact island work; and Battery settings
toggles update a notice while it is showing.

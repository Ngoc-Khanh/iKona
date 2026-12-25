# Island verification

How to prove an island change is right, what has been measured, and mistakes not to repeat.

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
   saves the frames, and exits 1 if any frame breaks [rule 1 or 2](geometry.md#rules) or no frame shows content. Start it just before
   triggering the state. Pass `--extent-leading`/`--extent-trailing` when the content asks for room;
   `--analyze DIR` measures saved frames again. The terminal needs Screen Recording permission.

   The script measures pixels, not who drew them: before trusting a failure, open the flagged frame and
   make sure the pixels are the island's (a system glow or another app's overlay can sit under the notch).

4. Open the saved frames zoomed in: check the vertical centre (notch height / 2 ± 0.5 pt), sizes against
   [Sizes and type](geometry.md#sizes), and the design being matched, if there is one.
5. Check the floating layout (a display without a notch) by eye.
6. With a high-contrast pattern behind the expanded island, check that the Default appearance blurs
   detail near the body and is sharp again beyond its 40 pt feather, and that any other appearance draws
   nothing outside the outline and keeps the content legible. Check that no halo appears in compact,
   hidden or locked states, and that it disappears with Reduce Transparency on.
7. Walk the feature's rows in the [manual test matrix](../DEVELOPMENT.md#manual-test-matrix-island-milestones).
8. Repeat the clearance check at a display scaling whose notch is 32 pt high and at one where it is
   38 pt, or report which height was not measured.
9. On a display without a notch, check that corners are concentric with the content and that nothing
   sits closer to an edge than on a notch island.
10. Turn Increase Contrast on and check that secondary text and tracks remain readable.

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

## Measured

Measured with the script; add a row when you measure a feature. A ✘ row breaks a rule and needs a fix.

| Feature     | State                                | Content x (pt)                | Gap to the notch                                                      |
| ----------- | ------------------------------------ | ----------------------------- | --------------------------------------------------------------------- |
| Lock screen | locked, and arriving (74 frames)     | 10 wide                       | 5.0 minimum; no pixels under the notch                                |
| Lock screen | unlocking, relocking, closing        | up to 16.5 wide, away from the notch | 5.0 minimum, spring overshoot included                          |
| Music       | artwork hover peek, cover 1.4×       | 751–779                       | 11.0 at full size; no pixels under the notch                          |
| Music       | new-track peek, cover 1.4×           | 751–779 (lit 0.08)            | 11.0 at full size, 10.0 on the spring overshoot; none under the notch |
| Music       | expanded, playing, no artwork image  | –784 (artwork tile)           | 6.0 leading, measured with `--lit 0.1`; no pixels under the notch     |
| Music       | opening and closing (60 frames)      | –784.5 (artwork tile)         | 5.5 minimum, measured with `--lit 0.1`; no pixels under the notch     |
| Music       | swap with Claude Usage, compact     | 70 frames                     | 4.0 minimum, 5.0 with Reduce Motion (`--lit 0.1`)                     |
| Music       | swap with Claude Usage, expanded     | 70 frames                     | 6.0 minimum, also with Reduce Motion (`--lit 0.1`)                    |
| Music       | expanded, opening, Reduce Motion     | 70 frames each                | 6.0 minimum (`--lit 0.1`)                                             |
| Music       | compact hugging the notch, and its peek (2026-12-22) | 765–785 and 1015–1031         | 5.0 both sides; no pixels under the notch                             |
| Claude Usage | compact at rest, API billing ("API") | 764–785 and 1017–1033 | 5.0 leading (21 pt mascot, was ✘ 3.5 at 16 pt tall); 7 trailing |
| Claude Usage | peek (hover), mascot 1.4× | 756–785.5 with a 4 pt shift | 4.5 with a 4 pt shift; now a 6 pt shift, about 6.5 computed, to measure |
| Calendar    | compact and its peek, opening and closing (47 frames, 2026-12-24) | not recorded                  | 5.0 leading, 6.0 trailing; no pixels under the notch                  |
| Calendar    | compact, after the alert closes (41 frames) | not recorded                  | 4.0 leading, 5.5 trailing                                             |
| Calendar    | page open, pulling and swapping with Music (407 frames) | not recorded                  | 5.5 leading, 14.0 trailing                                            |
| Calendar    | month steps, picked days and opening again (554 frames, 2026-12-24) | not recorded                  | 6.0 leading, 14.0 trailing                                            |
| Calendar    | wheel clicks to the page and back, day notice (341 frames, 2026-12-24) | not recorded                  | 5.5 leading, 14.5 trailing                                            |
| Calendar    | compact with the short minutes, at rest (1 frame) | not recorded                  | 5.0 leading, 6.0 trailing; outer margins 16 and 14                    |
| Calendar    | page with drifting months, days and swaps, also interrupted (713 frames, 2026-12-24) | not recorded                  | 5.5 leading, 14.0 trailing                                            |
| Calendar    | compact and its peek around those (136 frames, 2026-12-24) | not recorded                  | 5.0 leading, 5.5 trailing                                             |
| Calendar    | page with the day notice at the top: opening, pulls, swaps with Music (271 frames, 2026-12-24) | not recorded                  | 5.0 leading, 7.0 trailing                                             |
| Calendar    | the same with the 9 pt pull that stretches the content too (493 frames, 2026-12-24) | not recorded                  | 5.5 leading, 14.0 trailing                                            |

The lock screen is hidden from screen recording, so its rows (2026-12-23) come from the lock view drawn in a
plain window with a 220 pt notch, about 60 frames a second, not from the script.

Pill (2026-12-24): measured in a small test app, not in iKona itself, that hosts the real island view and window
with preview data for Music, Calendar, Battery and Monitor. It ran on a 1920 × 1080 display without a notch,
about 60 frames a second, also with Reduce Motion. At rest: Music and Calendar 78 pt with 27 pt between the
drawn pixels, Monitor 187, the battery notice 196, centred except Monitor (2.5 pt to the left, its left side
takes more room). Appearing and disappearing kept one width in every frame, a swap closed to 32 pt and closing
never went under 78. A pointer 6 pt outside the 78 pt pill opened nothing. Tests draw the rows except those of
Music and AirPods, which hold layers a test cannot draw, and check their gap and outer margins.

Droplets (2026-12-24): the same test app, now playing Monitor, a compact alert and an alert card in turn, on a
32 pt pill, a 220 × 38 notch and a 220 × 32 notch, about 60 frames a second; the pill also with Reduce Motion.
Before, Monitor came in about 30 pt to the left on the pill and 35 on the 38 pt notch; now it is in its place from
the first frame. On the pill a droplet reached 34 pt down at rest and 38 while popping out, cut flat at the top;
now all of it stays within the 32 pt row in every compact frame. On the 32 pt notch it stays within the row at
rest and reaches 2 pt below it for a moment as it pops out. An interrupted droplet was not recorded.

The 2026-12-22 Music row is the only one measured since the artwork and waveform moved to hug the notch;
its swaps, opening, closing and Reduce Motion still need measuring again.

Calendar rows: the app's own window was captured with simulated events, not the screen with the script, on a
38 pt notch. While the alert card closes, its blurred text and button pass through the notch's rows as the
card shrinks. All rows but the last two were measured with the day notice centred. With the notice at the top,
picked days were checked only on the page drawn in a plain window: no pixels under the notch. The event card and
the list of a day came after all of these rows. They were recorded on 2026-12-24 in the same plain window, also
with Reduce Motion, for their motion only; their clearance on the running app is not measured yet. Not measured:
Reduce Motion on the running app, a 32 pt notch, a display without a notch.

Music rows: measured on 2026-12-17 in a copy of the app that opened, closed and swapped the island through
its use cases. `--lit 0.1` also counts dim content such as the empty artwork tile, so in the expanded swap it
also catches the blurred halo of the leaving title under the notch; the default level does not.

### Monitor

Public Debug captures on 2026-12-21, built-in 1800 × 1169 pt display, notch x 790–1010 pt and 38 pt high.
Use `--extent-leading 42 --extent-trailing 37` for the compact row.

| Capture                                              | Measured result                                                                                                                                                                                                                                                                                                   |
| ---------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Cold menu entry, round 4, stationary pointer outside | 20 frames at a 30 ms minimum interval: 4 blank, 16 with content. First visible frame: leading x 714.0–782.5, trailing x 1014.5–1073.5; **4.5 pt** minimum gap. Subsequent frames: leading x 715.0–784.5, trailing x 1016.5–1080.0 across the captured frames; **5.5 pt** settled gap. No content under the notch. |
| Compact at rest, earlier integrated build            | In a separate 20-frame run, lit bounds were centered at y 19.25 pt leading and y 19.0 pt trailing, within 0.5 pt of the 19 pt notch midpoint. Minimum gap 5.5 pt; no content under the notch.                                                                                                                     |
| Full-width badge capture, round 2                    | RAM ring visible before CPU ring; CPU settled to its left. Resting silhouette centers were about 46.25 pt apart on the y 19 pt scanline. The farthest-left CPU silhouette sampled on that line was 55.5 pt inside the panel edge. This does not establish the neck origin or the widest continuous overshoot.     |
| Full-height body capture, round 2                    | Expanded overview outline measured **480 × 200 pt**, excluding panel reserve. Expansion was already in progress before the injected click; this measures the outline only, not click routing, pinning, hover, or transition clearance.                                                                            |
| Close from the pinned card, back to the demo         | 45 frames at 20 ms: **5.0 pt** minimum gap, no content under the notch. In a 60 fps recording the outline only shrank, 491.5 × 206.5 to 295.5 × 38 pt, and no frame was blank (about 350 ms were before).                                                                                                         |
| Compact Monitor to the demo                          | 60 frames at 20 ms: **5.0 pt** minimum gap, no content under the notch. In a 60 fps recording the width only shrank, 374.5 to 295.5 pt; the row was empty for about 0.1 s between the two contents.                                                                                                               |

These captures do not verify physical shortcut delivery, hover or pinning, closing with nothing left to
show, keyboard focus, the floating layout, or Reduce Motion. See the [Monitor manual checks](../DEVELOPMENT.md#monitor)
for the remaining scenarios.

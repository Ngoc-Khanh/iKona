# Island motion and interaction

How the island moves and answers input. **(Target)** is explained in [DESIGN.md](../DESIGN.md).

Each transition lasts 2 s at most (a hold is not a transition). Move an element to its new place
instead of removing and redrawing it, and keep elements from overlapping on the way.

## Interaction

| Action                                                        | Result                                                                                                                                                                              |
| ------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Rest the pointer for the hover delay, with expand on hover on | Previews it expanded until the pointer leaves, for every activity but the lock, or the home content when there is none                                                              |
| Rest the pointer with expand on hover off                     | Never opens; a click does                                                                                                                                                           |
| Click the island                                              | Expands, and pins it if the feature allows                                                                                                                                          |
| Scroll up or down over the open island, two fingers or the wheel | The island stretches a little with the hand; letting go past 80 pt switches to the calendar, or back. Letting go earlier, or after coming back under 68 pt, changes nothing. An area that scrolls by itself scrolls instead |
| Press the wheel over the open island                          | Switches to the calendar, or back, at once and without a stretch |
| Pointer leaves an unpinned island                             | Collapses after a 300 ms grace period. Coming back sooner keeps it open, as if the pointer had never left; a compact island has no grace                                            |
| Esc                                                           | Closes a pinned card (Monitor today)                                                                                                                                                |
| Something worth a look                                        | A compact peek or notice, about 2 s                                                                                                                                                 |
| Something urgent                                              | An alert takes the island and a pointer resting on it holds it; then what was open comes back. An expanded alert (the battery card) opens by itself and ignores the pointer leaving; a compact one (time to full) opens on a click or a resting pointer and closes on exit |

- A click never leaves iKona on its own. Opening the source app is an element inside the expanded card.
- Opening by pointing is a setting (Settings → Island → How it opens), on by default. Its delay is 1 to 5 s, 1 s by default.
- Only a pointer that comes to the island previews an activity. One the island grew under, or whose
  activity was replaced while it waited, opens nothing until it leaves and comes back.
- Compact content reacts as soon as the pointer arrives (a peek row); the card opens only after the
  delay.
- An activity may keep its sides compact under the pointer (`holdsSideHover`), so a line about that
  side can be read. Resting on the centre still opens it.
- There is no press-and-hold: a click already expands.
- Expand or alert only for an update that needs attention, and do not post a second notification for
  the same content.

## Pill motion

On a display without a notch, with the springs of the table below:

- **Appear**: fades in over 0.4 s at its own width from the first frame; only a peek grows meanwhile.
  **Disappear**: fades out over 0.4 s without changing width, unless it was moving (see Interrupted).
- **Open and close**: between the card and the pill's own width; the corners go from 16 to 32 and back.
- **Swap**: closes to a 32 pt dot, since there is no notch to close onto, and reopens at the next width. A
  compact alert, and leaving Monitor, go straight to the next width.
- **Interrupted**: goes on from the current width. A pill that comes back before it has faded out moves to
  its new width instead of jumping, and one hidden while it is a dot grows back from the dot as it fades.
- **Reduce Motion**: 0.2 s ease with no dot and no overshoot.

## Owned by the host (`IslandAnimation`)

| Motion                      | Animation                                                                                                                                                |
| --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Expand                      | spring 0.45 s, bounce 0.4                                                                                                                                |
| Collapse, hide              | spring 0.4 s, bounce 0                                                                                                                                   |
| Activity swap while compact | close onto the notch, spring 0.3 s; reopen, spring 0.6 s, bounce 0.12                                                                                    |
| Compact alert in or out     | straight to the next width, spring 0.45 s, no bounce; old content gone by about 0.15 s, next from 0.15 s, spring 0.3 s                                   |
| Compact Monitor to another  | straight to the next width, spring 0.2 s; then the next content, spring 0.3 s                                                                            |
| Expanded to another or none | outline collapses as above while the card fades, ease-in-out 0.28 s; next content from 0.3 s, spring 0.3 s                                               |
| Shared element              | travels and resizes with the outline, on its springs; fades with a held card (0.28 s); a new place with no travel under Reduce Motion                    |
| Content swap                | in: blur 8, rise 12, ease-out 0.3 s after 0.06 s; out: blur 5.6, up 12, ease-in 0.225 s                                                                  |
| Content reveal              | spring 0.3 s after 0.06 s; leave with ease-out 0.15 s                                                                                                    |
| Extra room (extent)         | grow spring 0.3 s, bounce 0.2; shrink 0.35 s; sideways 0.45 s                                                                                            |
| Pull                        | at most 9 pt taller (`9 × (1 − e^(−travel/50))`), never wider; the outline and its content stretch together from the top edge. Trails the fingers or the wheel a little: spring 0.5 s, bounce 0. One light haptic at 80 pt. Released: spring 0.45 s, bounce 0.4, about 1 pt past; a new pull goes on from the current size |
| Pull page swap              | on release, or on a press of the wheel (down to the page, up from it, no stretch), along the pull (`IslandDrift.page`). In: drift 12, blur 8, 0.3 s after 0.06 s; out: drift 12, blur 5.6, 0.225 s. The fling after the release does nothing. The page is forgotten 0.5 s after the island closes. Reduce Motion: no stretch, a 0.2 s fade |
| Button press                | scale to 0.85, a row to 0.94 from its leading edge, opacity 0.6; spring 0.2 s, bounce 0.3 (`IslandPressButtonStyle`). Reduce Motion: only the opacity, 0.2 s |
| Button under the pointer    | a white shape at 10 %, 15 % while pressed, behind small controls and rows; spring 0.4 s without bounce |
| Calendar's picked day       | the mark grows in place from 45 % and fades in on the new day while the old one shrinks and fades; the numbers cross-fade and the picked day's dots fade out; spring 0.2 s, no bounce. It never travels across other days. Reduce Motion: a 0.2 s fade |
| Calendar's month            | grid and title, the way of the step. In: drift 12, blur 4, 0.4 s after 0.05 s; out: drift 12, blur 2, 0.225 s, so two months are never readable over each other. None when the page opens. Reduce Motion: a 0.2 s fade |
| Calendar's day              | weekday and date, upwards; the leaving day dissolves at the notch's lower edge. In: drift 24, blur 8, 0.3 s after 0.05 s; out: drift 24, blur 4, 0.3 s. At once for a picked day, once its events are read for a new month. None when the page opens. Reduce Motion: a 0.2 s fade |
| Calendar's event card       | stays put for another event: its colour changes in 0.3 s, no bounce, and only its text moves, upwards. In: drift 12, blur 4, 0.4 s after 0.05 s; out: drift 12, blur 2, 0.225 s. To a day without events it fades in place (blur 4, 0.225 s) while the line drifts in 18, blur 4, 0.4 s after 0.15 s; back, the card drifts in the same way. Every minute only the changed digits roll, 0.3 s. Pressed, the whole card shrinks to 0.96, its text not dimmed. Reduce Motion: 0.2 s fades, digits change at once, no shrinking |
| Calendar's list of a day    | the card grows from its bottom edge and turns grey, spring 0.4 s, no bounce; the rows arrive like the card's text. The weekday stays; the large date leaves upwards (10, blur 4, 0.225 s) and the small one and the fold button arrive in 0.3 s after 0.08 s. Folding is the reverse, and a change midway goes on from the current height. Reduce Motion: the height changes at once, the content fades in 0.2 s |
| Hover                       | scale up to 1.09 × 1.15 from the top edge; width is capped by the reserved compact room; spring 0.35 s                                                   |
| Reduce Motion               | ease-in-out 0.2 s for all of the above                                                                                                                   |
| Content steps               | first after 0.1 s, then 0.05 s apart; from blur 4, scale 0.4 from the edge beside the notch, fade; spring 0.4 s, bounce 0.25; none with Reduce Motion    |
| Lock indicator              | out of the notch and back onto it like an activity swap while compact, in its own window; the lock arrives as content step 0 and fades out in 0.15 s; fades in place on a pill |
| Alert droplet               | out 0.54 s, back 0.46 s, following the island's right edge; a leaving alert waits 0.15 s before the island changes (not for another alert); with Reduce Motion it fades in place |

The outline, body tint, inner rim and native backdrop share one animation sample. The backdrop follows
the rendered body's width, height and offset, including a one-sided peek or hover scale, instead of
growing on a separate path from the base compact size. It is removed once the closing material
reaches zero, or immediately when transparency is unavailable. Reduce Motion uses the same short
ease-in-out as the outline, with no separate reveal delay.

A feature never animates its own entrance, exit or size, and never replays the host's entrance for a
value change. To bring its pieces in one after another, it gives each its place with
`islandEntranceStep(_:)` (step 0 first); the host owns the timing and plays the steps once per
activity, the first time its compact content is on screen. Reduce Motion skips them.

## Inside a feature

- A piece shown in both compact and expanded (Music's artwork and waveform) is a shared element
  ([CONVENTIONS.md](../CONVENTIONS.md#island-feature-design)): the host draws one copy and moves it, so
  the feature animates only its state.
- Music's paused artwork shrinks to 85% and dims to 60%, compact and in the player, spring 0.4 s, bounce
  0.3, none with Reduce Motion. Under the pointer the compact waveform makes way for play/pause in the same place,
  spring 0.25 s.
- A line too long for Music's peek rests 1.25 s, then glides left at 30 pt/s until its copy, 24 pt behind,
  takes its place, and starts over; 12 pt at each edge fades. A peek that closes and opens again for the
  same line goes on from where it was.
- Animate meaning only: a state flip (play/pause, mute, lock/unlock), a level, a peek.
- Use a short spring scoped to the value: `.animation(_, value:)`, 0.25–0.5 s, bounce 0–0.3. Examples:
  play/pause 0.25 s; speaker 0.3 s; peek 0.35 s bounce 0.2; lock swing 0.5 s bounce 0.3.
- The lock hugs the notch and its shackle opens away from it, so the body stays still and nothing grows
  towards the camera. On a pill it stays at the outer end and opens into the empty centre. After unlocking
  it holds 1.2 s, then the island closes onto the notch and the desktop island opens from there; locking
  again on the way reopens it from its current width. Locking closes an open card for good: what comes back is
  compact.
- Locking and unlocking play iKona's own clicks, once per change; a screen already locked when iKona starts
  makes no lock sound. They are 0.24 s, quiet and bright, a few contacts of 4–12 ms each: locking falls in
  pitch and settles, unlocking rises. `scripts/make-lock-sounds.py` makes them; never use a recording of
  another product.
- Reduce Motion: read `accessibilityReduceMotion` and pass `nil` (or a 0.2 s ease) so the end state
  appears without movement. The state must still be readable without the motion.
- With Settings → Music → Bars move with the music, the dancing bars take measured levels instead of
  their loop, 50 ms linear per reading, twenty a second. After 5 s of silence they go back to the loop; a pause settles them
  into dots and ends the capture.
- Endless loops (waveform, scrolling titles, looping video) stop while `isIslandContentVisible` is false. A loop may hand its
  drawing to Core Animation through the exception in [CONVENTIONS.md](../CONVENTIONS.md#presentation).
- A looping video (`LoopingVideo`) is paused while its content is hidden and shows a still frame
  (`.still(at:)`) with Reduce Motion.
- A meter shown for a new reading (a ring or a bar) fills from empty the first time its content
  is on screen: `IslandAnimation.meterFill`, spring 0.9 s after 0.25 s. Reduce Motion shows the reading
  at once. The Battery card's battery is not one: it is drawn at its level.
- The low battery ring grows from 13 × 20 to 31 × 31 around the fill on a 2 s cycle, gone by 1.2 s; it
  stops while the card is hidden and with Reduce Motion.
- A compact island that is leaving (closing, or handing off to another widget) while an adornment is
  out stays compact until the adornment's exit has finished, then closes or hands off. Opening never
  waits; the wait is capped at 1.5 s.
- An expanded card that closes into a different activity, or into nothing, stays mounted until the outline
  is down to the next compact size, so the next one never shows inside a half-closed card. Its compact row
  and adornments stay hidden on the way. The collapse aims at the room the next
  activity declares for its entry; room requested later from its view (`islandCompactExtent`), such as
  Music's track peek, opens after it appears. Lock, concealment, reopening and Reduce Motion do not wait.
- Compact Monitor hands off without closing onto the notch: its droplets go in, then the outline goes
  straight to the next width. Opening Monitor over another activity still closes onto the notch first, unless that is a compact alert.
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
  dimming its symbol), a thick neck sticks it back to the side of the island (by 0.28 s), and it slides
  straight into the body. It stays a level circle, only shrinks while sliding, and never drops, spreads
  or fades outside the island. Reduce Motion fades the detached badge in place over 0.2 s. The track
  peek keeps its own timing with Droplet. With Classic, a press while a track plays opens the peek
  0.25 s after the ear starts, even when the new song arrives sooner, so the ear leads and the title row
  follows; a peek already open stays. The glyph stays beside the notch, holds while the peek is open and
  closes with it.
- Monitor opens compact from the menu or shortcut. Its leading side reserves 42 pt extra for a 14 pt pulse
  and a 12 pt semibold label; its trailing side reserves 37 pt extra for a battery glyph and 12 pt tabular
  charge. Content is anchored 5 pt from the notch. No room is added below the compact row.
- Monitor's leading adornment uses two of the shared 36 pt droplets. RAM emerges first; CPU starts
  only once RAM settles and uses the outside edge of RAM's resting circle as its anchor. They return
  CPU first, then RAM, subject to the host's 1.5 s departure cap; the island moves on as soon as RAM is
  behind the body (0.86 s). Reduce Motion fades both at the same
  resting positions. The droplets reach up to 106 pt past the compact
  edge before scaling, plus compact handoff overshoot. The panel keeps at least 200 pt beside the compact island
  for them (`IslandMetrics.adornmentReserve`), less only on a display too narrow for it: a window that widens
  as they appear moves before its content does, which drew the island about 30 pt to the left for a moment.
  If the full motion will not fit on the selected display, both badges are omitted and the spoken values remain.
  Neither badge is a hit target; only Monitor's rendered compact row can extend the base click region. The extension is clipped to
  the same sampled outline, scale and offset as the body, so transparent corners stay passive. A sample
  belongs to one compact presentation on one display layout. The 4.5 pt screen-fixed clearance
  clip belongs to the Monitor compact row from its first visible frame, after the reveal and swap blur.
  It does not clip the expanded content or other widgets. Lock and concealment skip the departure
  animation. The separate lock-only panel keeps its indicator mounted across display changes.
- Monitor requests 480 × 200 pt for both overview and details. Two primary metric tiles sit above three
  secondary tiles; the content underneath the notch scrolls when it cannot fit. The CPU sparkline and
  detail timelines cover up to 60 seconds of actual readings. CPU uses blue `#408fe4`; RAM uses amber
  `#db7a34`. The 28 pt rings use a 2.25 pt round stroke, 25% matching track and 12 pt glyph. Missing
  readings leave only the track and break the timeline. Network directions use solid and dashed strokes
  on the same rate scale. Only a pinned Monitor can take keyboard focus in the nonactivating panel.
  The panel has no window animation of its own: the system fade would blank the island while it gives the
  keyboard back.
- Music's compact artwork grows 1.4× from 20 to 28 pt, matching the scale of other compact peeks, whenever the
  quick peek is open, whether a hover or a new track opened it. It grows toward the outside of the
  island, keeping the edge nearest the notch fixed, and only while the peek's 11 pt side room is open.
- An overshoot counts toward notch clearance ([rule 1](geometry.md#rules)).

## Cost

The island is always on, so its motion must be cheap. These rules come from CPU and memory measurements
of the running app:

- Do not drive a long-running loop from SwiftUI. Give it to Core Animation (`WaveformBars`,
  `ScrollingStrip`, `PulsingRing`, `LoopingVideo`).
- Do not use a `TimelineView` for a value that changes a few times a second: it keeps the display link
  running and lays the window out on every screen refresh. Redraw from a sleeping task, as
  `MusicProgressBar` does, and end it while paused or hidden. A short transition such as the Droplet may
  use one that is paused at rest.
- Do not fill or stroke the island outline with a gradient. Draw a plain gradient and clip it with the
  outline, as `IslandBackground` does.
- Do not join paths on every animation frame; build the outline as one contour, as `IslandShape` does.

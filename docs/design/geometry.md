# Island geometry

Shapes, sizes and notch clearance. Principles and the meaning of **(Target)** are in
[DESIGN.md](../DESIGN.md). Values come from the code (`IslandMetrics`, `IslandRootView`) and from
measurements on a 14" MacBook Pro at 1800 × 1169 (notch x 790–1010, 220 × 38 pt).

## Shapes

The island takes its shape from the display it is on; the user picks the display, never the shape. With All
displays each display has its own island, in its own shape.

|                  | Notch display                                     | Display without a notch (pill)               |
| ---------------- | ------------------------------------------------- | -------------------------------------------- |
| Position         | Flush with the top edge, merged with the hardware | Floating, 6 pt below the top                 |
| Height           | The notch height, read at runtime                 | 32 pt                                        |
| Centre           | **Forbidden**: nothing is drawn across the notch  | Left empty, so one layout serves both shapes |
| Width            | Notch plus both sides                             | Follows its content, 200 at most before extra room |
| Compact corners  | Top 6 (flare), bottom 10                          | Fully rounded, radius 16                     |
| Expanded corners | Top 16 (flare), bottom 32                         | 32 on all four                               |

The notch height depends on the model **and the display scaling**: the same 14" MacBook Pro reports
about 185 × 32 pt at its default 1512 × 982 and 220 × 38 pt at 1800 × 1169. Never hard-code it. Lay
compact content out to fit a **32 pt** height first; 38 pt then has room to spare. **On a 32 pt
notch only Monitor and the droplets have been measured**, in a test app, not on such a Mac.

## Compact island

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
  each side, at the notch's height. Without a notch the island floats, 32 pt high and 6 pt below the top.
- A pill is `2 × (7 + W + 12)` wide, where `W` is the provider's `compactContentWidth(for:)`, the wider of
  its two sides. The pill is 78 pt for Music and Calendar (`W` 20); with their extra room it is 187 for
  Monitor (`W` 35) and 196 for the battery notice (`W` 25). The host pads the 12 pt (`pillInnerInset`) on
  each side of the middle. A row below (a peek) brings the pill to 200 pt plus its extra room. The lock on
  the lock screen keeps a 200 pt pill.
- Each side box is `(compact width − notch width) / 2`. The host pads 7 pt (`compactInset`) at the outer
  edge, leaving **31 pt** for content, and centres the content in it both ways. Centre y = notch height / 2.
  Content that hugs the notch aligns itself there, inset `IslandSpacing.notchInset` (5 pt), and reads
  `islandHasNotch` so that on a pill it keeps the outer edge.
- Compact corners: top 6, bottom 10 (18 once the island opens room below). Do not draw your own outline.

### Rules

### Sides

- Each side is 38 pt by default. Keep it at 62 pt or less **(Target)**; ask the host for more only when
  a shorter label or unit will not do. The hard limit is 120 pt ([rule 3](#rules)).
- Keep the two sides balanced: their content widths differ by 24 pt at most **(Target)**. Shorten a
  label (`1.82 miles` → `1.8 mi`) or move it to the peek row before widening one side.
- Content hugs the notch, 5 pt from its edge, with no padding added towards the camera **(Target)**.
  Today content is centred in its side box, except Music, Monitor and the lock, which already hug the notch.
- On a pill the host keeps at least 24 pt between the two sides, as long as neither is wider than the `W`
  its provider declares. A drawing that spills outside its frame, such as a ring's stroke, counts.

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

### Aside droplet

- A circle 37 pt across (`IslandDroplet`: radius 13.5, drawn at 1.38 ×), centred on the compact row's
  height and 27.6 pt past the island's right edge. Its inner edge is 9 pt clear of the body. Expanded on
  a display without a notch it sits 3 pt nearer (`IslandRootView` `asideInset`).
- Designed for a 38 pt row. A shorter one draws the whole droplet, its badge and its distance smaller by
  row height / 38 (`IslandDropletFit`): on a 32 pt pill or notch it is 31 pt across, 23.2 pt past the edge
  (20.2 expanded on a pill). On a pill no frame of it stands above or below the row, whose top is not the
  screen's edge, and the end of the body it sticks to is drawn only while a neck joins them, so it never
  shows past a card's rounder corner at rest. All droplets follow this, Music's keys and Monitor's too.
- Its click square is the same circle (`IslandSurface.asideHitRect`), sent to the window with
  `setAsideHitRect`. It takes clicks only and is not a hover region.
- A badge inside is about 28 pt (a progress ring). Music shows its artwork alone, a 20 pt square with a
  5 pt corner, whose corners stay about 6 pt inside the circle. Both are sizes on a 38 pt row; on a 32 pt one they
  are drawn at about 24 and 17 pt.

## Expanded island

### Expanded island

- Size: notch + 160 × 140 pt, at least 340 × 176 (`IslandMetrics`). Corners: top 16, bottom 32.
- The host places expanded content below the notch (top inset = compact height) unless the provider sets
  `expandedContentSurroundsNotch`. Content that surrounds the notch (Music) keeps 18 pt margins.
- `expandedExtent(for:)` still sizes smaller cards from the compact island, bounded by the compact and
  standard expanded sizes. A provider may instead opt in with `preferredExpandedSize(for:)`, an absolute
  body size. The host bounds each dimension between the compact size and the selected screen's room,
  leaving 24 pt on each side and below for spring overshoot and, on a floating display, 6 pt above.
  With no request, the standard size is unchanged. See [CONVENTIONS.md](../CONVENTIONS.md#island-feature-design).
- During a size transition the panel keeps room for both the outgoing and incoming body until the host
  animation settles, without giving up its compact reserve. The expanded hit region follows the resolved
  body, not the panel's reserve or any decorative badges. Monitor routes native clicks through the
  current animated outline, including during opening, independently of the hover region. An expanded
  body that shrinks under a stationary pointer updates hit testing immediately but waits for pointer
  movement before collapsing.
  When the display layout changes, the panel keeps its frame until the replacement surface reports its
  first frame. That surface snaps to the new bounds instead of inheriting the old spring. The backdrop
  follows the animated outline; on a cold mask, the body stays opaque
  while the mask is prepared in the background.
- A pull stretches the island from its top edge by up to 9 pt. The panel keeps 10 pt below the body for it
  (`IslandMetrics.pullReserve`); the room is not a hit target.
- Expanded uses a single system backdrop. Default blurs the background beside and below the black
  body: 2 pt at the body, falling away at once and reaching sharp 40 pt out. The darkening there is the
  body's drop shadow alone; the backdrop adds no shade. Any other appearance draws only inside the outline, and an edge
  treatment fades with body height: flat up to 100 pt, rising evenly to full strength at 160 pt. This keeps
  a short body from drawing the menu bar's lower edge as a second ring inside it. A highlight keeps a
  floor of 0.02 to prevent stray pixels down the body's sides. Default fades across the 6 pt gap
  above the body on a floating display. The panel keeps 40 pt beside and below the body for it
  (`IslandMetrics.backdropOutset`), which adds no interactive area. It is absent at rest while hidden or compact,
  and always absent while locked or with Reduce Transparency on.

### Cards and corners

- A status card is 84–160 pt tall and follows its content. Rich content (a player, Monitor) may be
  taller.
- Corners are concentric: an element's radius is the outer radius minus its inset, with the same inset
  on both edges of the corner **(Target)**. With the 32 pt bottom radius, inset 12 gives radius 20 and
  inset 18 gives 14. A button in a bottom corner is a capsule, never a square.
- Judge an icon or text near a corner by its visual weight, not its bounding box: blur it to a blob and
  check the blob sits concentric.
- Separate blocks with an inset shape or a divider. Do not run a colour band to the island's edge.
- The first row sits beside the notch and uses both sides; on a pill it is one ordinary row
  **(Target)**. An element keeps the side it had while compact.

## Sizes

All sizes in points. Use these before inventing a new size; if a new one is needed, add it here.

### Compact sizes

| Role                         | Size                                                                                  | Examples                                     |
| ---------------------------- | ------------------------------------------------------------------------------------- | -------------------------------------------- |
| Leading artwork              | 20 × 20, radius 5                                                                     | Music artwork                                |
| Leading glyph | 13–16 tall, ≤ 21 wide (5 pt from notch) | Lock 10 × 13.2, Claude mascot 14 tall |
| Trailing indicator | 14–16 tall | Waveform 5 bars × 2 wide, 1.5 apart, 14 tall; Claude usage ring 16, 2.25 stroke; an "API" badge, 10 semibold rounded, white 0.85 |
| Play/pause under the pointer | White 15 semibold symbol (pause 9.5 × 12.5) in a 22 × 22 target, a 26 × 28 white glow | Music                                        |
| Battery time to full         | Glyph 31 × 15 with its bolt and 12 semibold percentage, time trailing; at the outer ends, 54 extra per side (92 in all); the card it opens is notch + 160 wide | Battery |
| Level bar                    | Capsule, 5 high                                                                       | A level HUD                                  |
| Peek row (`compactBottom`) | 44 below, 16 inset | Music, Claude Usage |
| Aside droplet | 37 across, centre 27.6 past the island's edge; on a 32 pt row 31 and 23.2 (20.2 expanded on a pill) | Music (artwork), Claude Usage (a 28 pt ring, 2.5 stroke, around the mascot 11 tall; no ring when only a cost is known), Monitor (a 28 pt ring) |

SF Symbols and drawn glyphs sit at 12–13.5 pt with `.semibold` or `.bold`, so they read at a glance
beside the notch. A glyph drawn to match a target symbol keeps that symbol's point size and weight
(the lock matches a 13.5 pt medium padlock: body 10 × 8 radius 1.6, shackle 7.3 wide, 1.3 stroke).

### Expanded sizes

| Role               | Value                                                                                                                                                                                     |
| ------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Insets             | 18 horizontal; 8 vertical for status cards, 12 for HUDs                                                                                                                                   |
| Row spacing        | 7–10                                                                                                                                                                                      |
| Level and progress | Capsule: 5 high (HUD), 4 (peek), 6 → 9 while dragging (Music progress)                                                                                                                    |
| Small icon button  | 11 semibold symbol in an 18 × 18 frame                                                                                                                                                    |
| Content-sized card | Battery: 62 below, 32 each side (360 × 100 on a 220 × 38 notch); 20 leading, 14 trailing, 12 bottom; 68 × 46 capsule with a 36 × 19 battery body and, on the charging card, a 10 × 15 bolt. On a pill, centred with no bottom inset |
| Music player       | Artwork 56 × 56, radius 14, at the 18 margin; the compact waveform, centred in a 24 × 24 box                                                                                              |
| Calendar page      | Music's size, below the notch's sides: month grid on the leading side, the day on the trailing one, its weekday on the line of the weekday initials. The event card is docked 12 from the bottom and the trailing edge: 184 × 49, radius 20, text 12 from its leading edge and 14 from its trailing one. As the day's list it grows upwards to `22 × events + 10`, 106 at most: rows 22 high, 6 pt dots, the fifth row cut so a longer list shows that it scrolls; the date folds into the weekday's line. Its compact row has the standard width (296 × 38), with a 17 pt date and minutes about as wide (49′) so both sides look even; its peek 332 × 82, its alert 380 × 100 like a status card |

For a status card, follow the Battery card: lead with the primary information and give secondary text
less emphasis. A player or chart may arrange things differently, but keep the same hierarchy. Type
sizes are in [style.md](style.md#type).

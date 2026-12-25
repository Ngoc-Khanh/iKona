# Island type and colour

Both shapes use the same type scale and colours. **(Target)** is explained in
[DESIGN.md](../DESIGN.md).

## Type

SF Pro. A value that changes uses monospaced digits, so the sides do not jitter.

| Role                             | Size and weight                                      |
| -------------------------------- | ---------------------------------------------------- |
| Compact label beside a glyph     | 12 semibold                                          |
| Compact value                    | 12 semibold, monospaced digits                       |
| Peek row                         | 13 semibold, white 0.675; a second part is medium    |
| Music peek                       | title 13 semibold 0.85, artist 13 medium 0.6         |
| Tiny badge                       | 10 semibold rounded, white 0.85                      |
| Expanded primary text            | 13–14 semibold (Music title 13.5 semibold)           |
| Expanded secondary text          | 11–12; medium at least **(Target)**, today regular or medium |
| Music artist                     | 12 medium, white 0.7                                 |
| Music elapsed and remaining time | 11 medium, monospaced digits, white 0.6              |
| Title on the Battery card        | 15 semibold, white; holds the percentage             |
| Subtitle on the Battery card     | 12 regular, `#76767C`; Low Power Mode in its amber   |
| Large value, one-number card     | 22 semibold, monospaced digits **(Target)**          |
| Calendar page's day              | weekday 12 semibold (today red); date 22 semibold, tracking −0.3, monospaced digits |
| Calendar page's event card       | title 13 semibold; time 12 medium in a light tint of the event's colour; "+N" 12 medium, white 0.65 |
| Calendar page's list             | title 12 medium; time 11.5 medium, monospaced digits, white 0.65 |

## Colour

The island body is pure black by default. Content is white, with emphasis set by opacity:

| Use                               | White opacity | With Increase Contrast **(Target)** |
| --------------------------------- | ------------- | ----------------------------------- |
| Primary content, icons            | 1.0           | 1.0                                 |
| Values, names                     | 0.8–0.85      | 1.0                                 |
| Secondary text                    | 0.65–0.72     | 0.85                                |
| Tertiary text, paused or disabled | 0.5–0.6       | 0.7                                 |
| Tracks, tiles                     | 0.12–0.25     | 0.35                                |

- **Look when open** (Settings → Island) affects the expanded body and its transition. Solid uses an opaque black
  body; any other appearance keeps the host's outline and content geometry. The body stays opaque until
  the backdrop is ready and whenever it is unavailable, including on the lock screen or with Reduce
  Transparency on.
- A feature's accent colours stay inside the feature. Only the host controls the island body.
- The Battery card's charging and low battery notices have three colours each: a bright one for the level fill
  and the low battery ring, a darker one for the drawn battery's body and cap, and the darkest for the capsule
  behind it. Charging is
  green (`#32D74B`, `#1D6B32`, `#0B2A14`) and low battery red (`#FF4757`, `#7F1F27`, `#2D0D12`). Low Power
  Mode is a state that is on, so its capsule is solid amber (`#FBBD3A`), with a black battery and an amber
  level. On power, the charging card draws a white bolt over the battery,
  cut out from it by a 3 pt stroke in the capsule colour.
- The Calendar page's event card is filled with 26 % of the event's calendar colour over black, its time in that
  colour mixed with 60 % white. Open as a list the card is grey (`#1C1C1E`) and each event keeps its colour in a
  dot. Today's finished events are at 45 %.
- One accent per activity, used on both sides. An existing feature keeps its accent. A new timed
  activity takes: timer orange `#FF9F0A`, trip green `#30D158`, health pink `#FF375F`, media purple
  `#BF5AF2`.
- Never signal by colour alone: pair it with an icon or text.
- A notch island has no key line: it must read as part of the hardware. A pill has a neutral hairline
  rim, white 0.12, so it does not sink into a dark wallpaper **(Target)**.

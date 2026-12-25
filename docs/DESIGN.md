# Island Design

How island content looks and behaves, on a notch and as a floating pill. It follows the ideas behind
Apple's Live Activities (glance, concentric shapes, continuity) and takes its numbers from the running
app. This is iKona's design, not one published by Apple.

**Read this before writing or reviewing any island UI**, then the files it points to, and finish every
island UI change with [Verification](design/verification.md#verification).

[CONVENTIONS.md](CONVENTIONS.md#island-feature-design) says who owns what (the host owns the outline,
transitions and room; a feature supplies content through `IslandContentProvider`).

## Reading a rule

A rule without a mark describes the app as it is. A rule marked **(Target)** is agreed but not built:
do not claim the app does it, and do not "fix" it in passing inside an unrelated change.

## Where to look

| You are changing                                   | Read                                      |
| -------------------------------------------------- | ----------------------------------------- |
| Shape, size, corners, anything near the notch      | [geometry.md](design/geometry.md)         |
| Text, colour, contrast                             | [style.md](design/style.md)               |
| Animation, hover, click, alerts, cost              | [motion.md](design/motion.md)             |
| Checking a change, measured numbers, past mistakes | [verification.md](design/verification.md) |

## Scope

One design for activities with a start and an end (a timer, a file transfer) and for standing states
(Music, Battery, Claude Usage, Lock screen), with or without a notch.

## Principles

1. **Glanceable.** One main value. Show information that is live, not only a static logo.
2. **Three places: leading, trailing, body.** A feature writes its content once; the host places it on
   a notch or a pill. The centre is forbidden on a notch and left empty on a pill.
3. **Balanced.** The two sides are about equally wide. Shorten before widening.
4. **Concentric.** Inner radius equals outer radius minus inset.
5. **Continuous.** Expanding keeps each element on its side and moves it instead of redrawing it.
6. **Alert by expanding.** Only for what deserves attention, without a duplicate notification.
7. **Black body.** Accents belong to the feature; only the host controls the body.
8. **Usable by everyone.** Reduce Motion, Reduce Transparency, Increase Contrast **(Target)**, VoiceOver.

## Activities

- One activity shows at a time: the highest priority, then the most recent. Priority, from high to low:
  alerting, ending soon, newest.
- An alert takes the island from whatever is open and gives it back: compact returns to compact, an open
  card reopens on the same activity (compact if it is not pinned and the pointer has moved off it), a
  pinned card stays pinned. An alert shrinking away from a still pointer is not the pointer leaving.
- While the alert is there, the standing activity it displaced waits in a droplet: a circle of about
  37 pt (31 pt on a 32 pt high island) beside the island's right edge with that activity's
  badge. One droplet, only beside an alert;
  a volume or brightness HUD shown over a live alert keeps the droplet. Clicking it closes the alert.
  Level HUDs and the lock screen are not alerts.
- Remove an activity as soon as it ends. A timed activity should not outlast 8 hours.
- Show only a harmless summary of private data, above all on the lock screen.
  The music card there shows the track and its controls while music plays; its setting says anyone at the
  Mac can use them, and turns it off.
- The island is hidden under full screen and Mission Control.

## Accessibility

- With Reduce Motion the end state appears without movement and stays readable.
- With Reduce Transparency the body is opaque.
- VoiceOver reads each activity as one whole sentence; not checked for every content yet.
- **(Target)** Every main action has a keyboard path, through the menu bar or a shortcut.

## Known gaps

The app does not meet these yet. Each needs its own change and verification.

- Increase Contrast changes nothing.
- On a 32 pt notch only Monitor and the droplets have been measured, in a test app.

## Open questions

- How can the app tell reliably that a wide compact island covers another app's menu or a status item?
- What should the island do on a Mac display that has its own system Dynamic Island?

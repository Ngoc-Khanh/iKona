# Changelog

Changes that people using iKona will notice, newest first. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow
[Semantic Versioning](https://semver.org/). Downloads are on the
[Releases](https://github.com/Ngoc-Khanh/iKona/releases) page.

## [Unreleased]

## [1.0.0] - 2026-12-26

The first release. The app is signed but not notarized, so each version needs one Terminal command before its
first launch ([install guide](docs/INSTALL.md)).

### Added

- **Music:** artwork and a playing waveform beside the notch. Open the island to play, pause, skip, scrub and pick
  the audio output. Works with Apple Music, Spotify and other players.
- **Music:** Previous and Next feedback at the edges of the island when you press the media keys.
- **Music:** the waveform can move with the sound of the playing app. It is off by default; switch it on in
  Settings → Music. macOS asks to allow System Audio Recording and shows a purple dot while music plays; nothing is
  saved or sent.
- **Calendar:** with the island open, scroll up or down with two fingers or the mouse wheel, or press the wheel, to see
  your month and what is on each day. Do it again to go back. iKona asks for calendar access only when you press Allow.
- **Calendar:** your next event shows beside the notch from an hour before it starts, when nothing else is there. Five
  minutes before, a card opens with a Join button if the event has a video call link. Choose the time and the
  calendars, or turn it off, in Settings → Calendar.
- **Claude Usage:** how much of your Claude Code session and weekly limits you have used, and when they reset. Turn it
  on in Settings → Claude, then open it with Show Claude Usage in the menu bar or Control–Option–Command–U. It can
  also stay on the island while you use Claude Code, and tells you at 75 % and 90 %. It is off by default and needs
  Claude Code on your Mac.
- **Battery:** a card opens when you plug in, when the battery runs low, or when Low Power Mode turns on. A small
  notice shows the time to full once macOS has worked it out.
- **Lock screen:** a lock beside the notch that swings open when you unlock, with a soft click. Turn the sound off in
  Settings → Lock Screen.
- **The island:** rest the pointer on it, or click it, to open what it shows. When a notice arrives, what was there
  waits in a small circle beside it; click the circle to go back.
- **The island:** it tucks into the notch while Mission Control is open or an app fills the screen, and comes back when
  you leave.
- **Displays:** choose which display the island lives on. On one without a notch it is a pill, only as wide as what it
  shows.
- **Settings:** a pane for each feature, Open iKona when you turn on your Mac, a check for updates, and English or
  Vietnamese.

[Unreleased]: https://github.com/Ngoc-Khanh/iKona/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/Ngoc-Khanh/iKona/releases/tag/v1.0.0

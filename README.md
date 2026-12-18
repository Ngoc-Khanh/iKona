<!-- markdownlint-disable MD033 MD041 -->

<p align="center">
  <img src="iKona/Assets.xcassets/AppIcon.appiconset/icon-128@2x.png" width="128" height="128" alt="iKona app icon">
</p>

<h1 align="center">iKona</h1>

<p align="center">
  <strong>A Dynamic Island for your Mac.</strong><br>
  Your music, battery and lock screen, right at the notch.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-27.2%2B-000000?logo=apple&logoColor=white" alt="macOS 27.2 or later">
  <img src="https://img.shields.io/badge/Apple%20Silicon-only-555555" alt="Apple Silicon only">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL%20v3-blue" alt="GPL v3 license"></a>
  <a href="https://ko-fi.com/ngockhanhkrug"><img src="https://img.shields.io/badge/Ko--fi-support%20iKona-FF5E5B?logo=kofi&logoColor=white" alt="Support iKona on Ko-fi"></a>
</p>

<p align="center">
  <a href="#whats-in-the-island">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#support-ikona">Support</a> ·
  <a href="#contributing">Contributing</a>
</p>

![Your notch has range: illustrations of Next-track feedback beside the music island, a Charging notice and a lock icon in the notch](docs/images/hero.svg)

## What's in the island

- **Music** — artwork and a playing waveform beside the notch; open the island to play, pause, skip,
  scrub and pick the audio output. Works with Apple Music, Spotify and other players.
- **Battery** — a short notice when you plug in, when the battery runs low, or when Low Power Mode turns on.
- **Lock screen** — a lock icon in the island that swings open when you unlock.
- **Settings** — a pane for each feature, in English or Vietnamese.

|                                                    Previous / Next                                                    |                                     AirPods (simulated, coming soon)                                     |
| :-------------------------------------------------------------------------------------------------------------------: | :------------------------------------------------------------------------------------------------------: |
| ![Previous makes the left edge of the island pop out; Next does the same on the right](docs/images/previous-next.gif) | ![The island shows an AirPods connection with a rotating case and battery ring](docs/images/airpods.gif) |

### Coming soon

**Claude Usage** — your Claude Code session and weekly limits, one glance from the notch.

![Hover over Clawd to preview the five-hour limit, then over the usage ring to see the weekly bar. Exact values are hidden.](docs/images/claude-usage.gif)

**Clear and Glass** — two translucent looks for the open island.

|                                        Clear                                         |                                       Glass                                        |
| :----------------------------------------------------------------------------------: | :--------------------------------------------------------------------------------: |
| ![Clear: sharp refraction through the expanded player](docs/images/island-clear.png) | ![Glass: soft blur through the same expanded player](docs/images/island-glass.png) |

## Install

Runs on Apple Silicon with macOS 27.2 or later.

**1.0.0 is in beta.** Download the DMG from [Releases](https://github.com/Ngoc-Khanh/iKona/releases), then
follow the install guide in [English](docs/INSTALL.md) or [Tiếng Việt](docs/INSTALL.vi.md). What changed
in each version is in the [changelog](CHANGELOG.md).

## Support iKona

iKona is free and built by one person in their spare time. Until it is notarized by Apple, every install
and update needs a Terminal command. Notarization needs a paid Apple Developer Program membership
(US$99 a year).

If iKona is useful to you, a coffee on Ko-fi helps pay for the membership first, so installing becomes a
plain drag to Applications, and then for the time to build what comes next.

<a href="https://ko-fi.com/ngockhanhkrug"><img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-Ko--fi-FF5E5B?style=for-the-badge&logo=kofi&logoColor=white" alt="Buy me a coffee on Ko-fi"></a>

Starring the repository and reporting bugs help too.

## Contributing

Bug reports and pull requests are welcome. Start with the [contributing guide](CONTRIBUTING.md), then the
[development guide](docs/DEVELOPMENT.md) and the [coding conventions](docs/CONVENTIONS.md).

## License

[GPL v3](LICENSE) · [Trademark policy](TRADEMARK.md) · [Contributor License Agreement](CLA.md)

Clawd belongs to Anthropic and is not licensed under the GPL. iKona is not affiliated with or endorsed by
Anthropic or Apple.

<p align="center">Made by <a href="https://github.com/Ngoc-Khanh">Ngoc Khanh</a></p>

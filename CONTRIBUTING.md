# Contributing to iKona

## Before you start

For a bug report, search the existing issues first. If you open a new one, include the iKona version or commit, your macOS version, the shortest steps that reproduce the problem, and what you expected to see. For an island layout bug, say which display you used, whether it has a notch, and whether the island was compact or expanded. Crop private information out of screenshots and logs.

Small fixes and documentation corrections can go straight to a pull request. For a new feature, open an issue to discuss the behavior first. Get maintainer approval **before** adding a dependency, using a private Apple API, or changing Xcode project settings, signing, entitlements, or the sandbox. See the full [approval list](AGENTS.md#approval-required).

## Make and test your change

1. Create a branch from `main`. Follow the [development guide](docs/DEVELOPMENT.md#run-from-xcode) to build and run iKona in Xcode.
2. Read the [coding conventions](docs/CONVENTIONS.md) and follow an existing example in the layer you are changing. For island UI, also follow the [island design](docs/DESIGN.md) and run its verification. For a bug fix, start with a test that fails for the reported behavior and passes with the fix.
3. For package changes, run `swift test --package-path Packages/IKonaKit` from the repository root. Build the app for code changes. The [development guide](docs/DEVELOPMENT.md) has the commands and a [manual test matrix](docs/DEVELOPMENT.md#manual-test-matrix-island-milestones) for behavior that needs a real display, pointer, or player.

## Sign the Contributor License Agreement

Before your first pull request can be merged, sign the [Contributor License Agreement](CLA.md) by ticking its box in the pull request template. You keep the copyright to your work. The agreement lets the maintainer ship your contribution in iKona under the [GPL v3](LICENSE) and under other terms, such as a paid edition that funds the project. Your contribution always stays available under the GPL in this repository. Only submit work you wrote or have the right to submit, and name any third-party code and its license.

## Open a pull request

Keep the PR focused on one change and target `main`. Use English Conventional Commit messages, for example `fix(island): keep the compact preview open on hover`.

- Explain what changed and why, and link the issue if there is one.
- List the tests and manual checks you ran. Name anything you could not verify, such as behavior on an external display. For a docs-only change, check the links and note that no app tests were run.
- For a visible change, include a screenshot or short recording that shows the affected state. Update the relevant docs if behavior or setup changed.
- Tick the Contributor License Agreement box.

Forks that you distribute must use their own name and icons. See the [trademark policy](TRADEMARK.md).

# AGENTS.md

Shared rules for every AI coding agent (Claude Code, Codex, Cursor, Copilot, …) working in this repository.
This file is the **single source of truth** for agent rules. Agent-specific files such as `CLAUDE.md`
only reference it — never copy rules from here into them.

## Project

If `docs/pro/AGENTS.md` exists, you are in the Pro repository: follow it too.

iKona is an open-source, Dynamic Island-style interaction layer for macOS: a floating "island" near the
top of the screen with compact and expanded states, native animations, a modular widget (feature) system,
system integrations and — later — third-party plugins.

Stack: Swift, SwiftUI, AppKit, Swift Concurrency, Swift Testing, Swift Package Manager.
**Rust is out of scope for the MVP.**

| Document                                     | Purpose                                         |
| -------------------------------------------- | ----------------------------------------------- |
| [README.md](README.md)                       | Project introduction                            |
| [docs/CONVENTIONS.md](docs/CONVENTIONS.md)   | **Authoritative** coding and architecture rules |
| [docs/DESIGN.md](docs/DESIGN.md)             | **Authoritative** island design (`docs/design/`) |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Module boundaries, data flow, risks             |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)   | Build, test, debug                              |
| [CHANGELOG.md](CHANGELOG.md)                 | User-facing changes per version                 |

## Conventions — read before writing code

**Before writing or reviewing any code, follow @docs/CONVENTIONS.md.** It is the authoritative style and
architecture guide. If a decision conflicts with it, fix the decision, not the guide.

Before adding something new (a use case, port, repository, ViewModel, feature folder), read at least one
existing example of the same kind and follow its shape. Do not invent patterns.
For new or changed Island content, apply [Island feature design](docs/CONVENTIONS.md#island-feature-design)
by default, even when the task describes only the feature's content.

**Before writing or reviewing any island UI, read [docs/DESIGN.md](docs/DESIGN.md)** and the files in
`docs/design/` it points to: notch clearance, sizes, type, colour and motion. Island UI is done only after
[Verification](docs/design/verification.md#verification) passes on the running app; report the measured numbers.

## Commands

```bash
# Build the app
xcodebuild -project iKona.xcodeproj -scheme iKona -destination 'platform=macOS' build

# Tests (all logic is tested in the package; the app target has no test targets)
swift test --package-path Packages/IKonaKit

# Island content against the notch (app running, state on screen)
swift scripts/island-clearance.swift --frames 20 --interval-ms 30

# Release DMG signed with the self-signed identity (once per Mac: scripts/create-signing-identity.sh)
scripts/release.sh
```

If `xcodebuild` fails with _"requires Xcode, but active developer directory … is a command line tools
instance"_, prefix the command with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
Never run `sudo xcode-select` yourself.

## Approval required

Ask the user **before**:

- Modifying application source code while a task is planning/documentation only.
- Adding any external dependency (Swift packages, binaries, scripts that download code).
- Changing the Bundle Identifier, deployment target, signing, entitlements, App Sandbox, or Info.plist keys
  such as `LSUIElement`.
- Changing the Swift language mode of the app target.
- Using private Apple frameworks or APIs.
- Changing the Xcode project configuration (including linking packages) or editing
  `iKona.xcodeproj/project.xcproj` by hand.
- Implementing features during an architecture migration.

## Architecture in one screen

Clean Architecture, **layer first, feature second**, in the local package `Packages/IKonaKit`
(details: `docs/ARCHITECTURE.md`, rules: `docs/CONVENTIONS.md`).

```
IKonaPresentation ─▶ IKonaApplication ─▶ IKonaDomain ◀─ IKonaData
                                              ▲
                                     IKonaInfrastructure
app target iKona = Composition Root (the only place that constructs implementations)
```

- Features (`Island`, `Music`, `Battery`, `Calendar`, `ClaudeUsage`, `Monitor`, `LockScreen`, `Settings`) are folders inside each layer.
  A feature uses another only through **Island's use case contracts**.
- Every operation is a use case: protocol `<Action><Resource>UseCase` + `Command` + `Result`, implemented
  by `Default<Action><Resource>UseCase`.
- Ports live in `IKonaDomain/Ports/`; Data and Infrastructure implement them.
- Constructor injection from the Composition Root only — no service locators, singletons or dependency
  construction in views.
- AppKit only in Infrastructure and the app delegate, plus the animation-only exception in
  `docs/CONVENTIONS.md` §Presentation. Preserve Apple Silicon compatibility.
- If a change needs to break a boundary, stop and propose an architecture change instead, and explain
  the decision and its reason in the pull request.

## Xcode project

- The project file is `iKona.xcodeproj/project.xcproj` (new JSON format). Do not edit it by hand.
- `iKona/` is folder-synchronized: a new `.swift` file placed in it belongs to the app target
  automatically. The project has no test targets; tests live in the package.
- The App Sandbox is disabled for the Music helper ([architecture](docs/ARCHITECTURE.md#app-and-modules)).
  Changing that setting still requires approval.

## Testing

- Swift Testing for unit tests — layout and doubles: `docs/CONVENTIONS.md` §Tests.
- Domain, Application, Data and ViewModels must have unit tests. Bug fixes start with a failing test.
- Only report work as done after the build succeeds and the relevant tests pass; say explicitly what was
  not run.

## Task review

- Before reporting a code task as complete, have an independent reviewer check the full task diff
  (including uncommitted changes) against the task requirements and [coding conventions](docs/CONVENTIONS.md).
- Verify the findings. Fix confirmed important issues, rerun the relevant tests, and have the fixes
  reviewed. If independent review is unavailable, report that the task is awaiting review, not complete.
- For documentation-only tasks, check the content and affected links instead.

## Git

- Default branch `main`; remote `origin` → https://github.com/Ngoc-Khanh/iKona.git
- Commit or push only when asked. Never force-push `main`.
- Code is GPL v3; the name and icons follow [TRADEMARK.md](TRADEMARK.md). Never merge an outside pull
  request whose author has not ticked the [CLA](CLA.md) box, and never add third-party code or assets
  without naming their license.
- Commit messages follow Conventional Commits in English: `feat(island): add island arbiter`,
  `docs(architecture): …`, `chore(config): …`. Split unrelated changes into separate commits.
- Never commit `xcuserdata/`, `DerivedData/`, `build/`, `.build/` or secrets (see `.gitignore`).

## Keeping docs current

- Coding rule added or changed → `docs/CONVENTIONS.md` (before the code that relies on it).
- Island principle added or changed → `docs/DESIGN.md`; size, type, colour, motion or visual check →
  the matching file in `docs/design/`.
- Module, dependency or build-setting change → `docs/ARCHITECTURE.md`.
- New feature folder or significant export → `Packages/IKonaKit/README.md`.
- Build/test/debug change → `docs/DEVELOPMENT.md` and the _Commands_ section above.
- Change a user would notice (feature, fix, permission, install step) → a line under `## [Unreleased]`
  in `CHANGELOG.md`, written for users, not developers. A release renames that section to its version
  and date, and its release notes reuse those lines.
- Agent rules go into `AGENTS.md` only, never `CLAUDE.md`.

---
name: git-commit
description: Commit changes in a git repo — survey the diff, group changed files by logical unit, and write Conventional Commits messages. Use when asked to commit, stage files, split a diff into multiple commits, or write a commit message.
---

# Git Commit — Conventional Commits Assistant

Goal: when the user asks for a commit, Claude must **understand exactly what is being committed**, **group changed files logically**, then produce **several small, clear commits** named per the Conventional Commits spec — instead of lumping everything into one vague commit.

## Overall workflow

1. **Survey the changes** — never commit blindly.
2. **Analyze & group files** by logical change (not alphabetical order).
3. **Propose a commit plan** (the list of intended commits) and get user confirmation before running a real `git commit`.
4. **Write Conventional Commits messages** for each group.
5. **Execute**: `git add` per group, then `git commit` one commit at a time.

Never `git push` unless the user explicitly asks.

---

## Step 1: Survey the changes

Always run these commands before doing anything else — don't guess what changed:

```bash
git status -s
git diff --stat
git diff            # unstaged changes
git diff --staged   # staged changes (if any)
git log --oneline -5   # to pick up the repo's recent commit style
```

If many files changed, use `git diff -- <file>` to inspect important files one at a time instead of reading one enormous diff at once.

If there are untracked files (`??` in `git status -s`), ask the user whether to include them — never silently add stray files (build artifacts, `.env`, `node_modules`, junk files) to a commit.

## Step 2: Group files logically

This is the most important part. Don't group files by the order they appear in `git status` — group them by **what the change means**:

- **By service/module**: files in the same directory/service serving the same feature → one group.
- **By change type**: a refactor unrelated to a new feature goes in its own commit; don't merge them.
- **Feature vs. supporting work**: keep core code (feat/fix) separate from tests, docs, and config when those are large enough to stand alone; if a test is tightly coupled to one feature, fold it into that feature's commit.
- **Unrelated files** (e.g. fixing a bug in service A while adding a feature in service B at the same time) → **always split into 2+ separate commits**, even when the user just typed "commit for me" — don't lump them together for convenience.
- If one file contains hunks belonging to two different concerns (e.g. a bug fix plus an unrelated refactor in the same file), consider `git add -p <file>` to stage individual hunks instead of forcing the whole file into one commit.
- Generated/build output, auto-generated lockfiles, or files with no logical content of their own (e.g. `package-lock.json` changing only because a lib was installed) should ride along with the commit that caused them (e.g. the commit adding the dependency), not be split off pointlessly.

## Step 3: Propose the commit plan before executing

Before running real `git add`/`git commit` commands, present a plan to the user, for example:

```
Proposed split into 3 commits:

1) feat(auth): add OAuth2 authentication for login
   - src/auth/oauth.ts
   - src/auth/callback.ts
   - src/routes/auth.ts

2) fix(payment): correct amount rounding at checkout
   - src/payment/calculator.ts

3) chore(deps): upgrade axios to 1.7.2
   - package.json
   - package-lock.json

Do you confirm these groups and messages? (you can edit them before committing)
```

Only proceed with real `git add`/`git commit` after the user confirms (or, if the user has explicitly said "just commit, no need to ask", you may skip the confirmation step for the rest of the session).

## Step 4: Conventional Commits spec

Format:

```
<type>(<scope>): <short description, present tense, no leading capital, no trailing period>

[body - optional, explain "why" rather than "what", since the diff already shows what]

[footer - optional: BREAKING CHANGE: ..., Refs: #123, Closes: #123]
```

### Commit type table (`type`)

| type       | When to use                                                                        |
| ---------- | ---------------------------------------------------------------------------------- |
| `feat`     | Add a new feature for users/the system                                             |
| `fix`      | Fix a bug                                                                          |
| `refactor` | Restructure code without changing behavior — neither a bug fix nor a feature       |
| `perf`     | Improve performance                                                                |
| `style`    | Formatting, whitespace, semicolons — no impact on logic                            |
| `test`     | Add/modify tests                                                                   |
| `docs`     | Documentation-only changes (README, large comments, docs/)                         |
| `build`    | Build system or dependency changes (webpack, package.json, Dockerfile build stage) |
| `ci`       | CI/CD configuration changes (GitHub Actions, GitLab CI...)                         |
| `chore`    | Miscellaneous work not covered above (update .gitignore, linter config...)         |
| `revert`   | Revert a previous commit                                                           |

### Scope

`scope` = the affected service/module/package, lowercase and short: `feat(auth)`, `fix(payment-service)`, `refactor(user-api)`, `chore(deps)`.

- Determine the scope from the paths of the changed files (the first meaningful service/module directory name) — don't guess.
- If a change spans multiple scopes that can't be split (rare, since Step 2 already grouped them) or affects the whole repo (e.g. reformatting the entire project), the scope may be omitted: `chore: format entire codebase with prettier`.
- Keep scopes consistent with previous commits in the repo — check `git log --oneline -20` to pick up the exact scope names already in use (e.g. the repo uses `auth-service`, not `auth`).

### Breaking change

If a change breaks backward compatibility, add `!` after the type/scope and a `BREAKING CHANGE:` footer:

```
feat(api)!: change response format of the /users endpoint

BREAKING CHANGE: the `name` field is split into `firstName` and `lastName`
```

### Short description (subject line)

- Present tense, imperative: "add", "fix", "remove" — not "added", "fixes".
- Under ~72 characters when possible.
- Say **what changed**, don't restate file names (they're already in the diff).
- Avoid vague descriptions like "update code" or "fix bug" — state exactly what was fixed.

## Step 5: Execute

For each group in the confirmed plan:

```bash
git add <file1> <file2> ...
git commit -m "type(scope): short description" -m "body if needed"
```

Use multiple `-m` flags to separate subject and body instead of a complex heredoc, unless the body is long/multi-paragraph, in which case use:

```bash
git commit -m "type(scope): short description" -m "$(cat <<'EOF'
Explain in detail why the change was made, if necessary.

Refs: #123
EOF
)"
```

After committing all groups, run `git log --oneline -n <number of commits just created>` to show the user the final result. Never `git push` unless asked.

## Notes / edge cases

- If the user has only **one small, isolated change** (1-2 files, one clear purpose), don't over-engineer multiple groups — propose a single commit message and confirm quickly.
- If the repo uses a different convention (not Conventional Commits — e.g. a different Angular style, or team-defined types like `hotfix`, `wip`), follow the existing convention visible in the repo's `git log` rather than imposing the default type table above.
- Never commit files containing secrets/credentials exposed in the diff (API keys, passwords, private keys...) — if you spot any, warn the user immediately and propose excluding the file from the commit or using `.gitignore`/`git-secrets` first.
- If there are unresolved merge conflicts, or the repo is in a detached HEAD / mid-rebase state, stop and tell the user instead of trying to commit.

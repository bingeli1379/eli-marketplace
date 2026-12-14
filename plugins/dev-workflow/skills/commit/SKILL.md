---
name: commit
description: Use when committing staged changes, or whenever the user asks to commit in ANY phrasing — "commit", "ai commit", "commit 一下", "幫我 commit", asks for a commit message to be written, or runs /commit. Applies even when the commit looks trivial enough to just run `git commit` directly — do not hand-roll the message, invoke this skill.
allowed-tools: Bash(git add:*), Bash(git status:*), Bash(git diff:*), Bash(git log:*), Bash(git commit:*), Bash(git apply:*)
---

# Commit Message Generation

**Goal**: Commit what the user staged, or, with nothing staged, group the uncommitted changes into logical commits, each following Conventional Commits.

## Context (gather first)

Run these and read the output:

- `git status --short` — what changed (untracked files show as `??`)
- `git diff --cached --stat` — what is already staged
- `git diff --stat HEAD` — per-file change size
- `git log --oneline -10` — recent commits, for style reference

User instruction (optional): `$ARGUMENTS` (the text passed after the command, or on Codex the commit instructions outside skill mentions. Empty if none)

## Flow

1. **Honor the user instruction first.** If `$ARGUMENTS` says how to commit (e.g. "one commit", "split X and Y", named files, or a fixed message), follow it and skip any grouping decision it already resolves.
2. **A non-empty staged set is the commit.** With `$ARGUMENTS` silent on scope and `git diff --cached` non-empty, commit exactly what is staged as one commit (`git commit`, never after `git add -A` or `git add .`), its message written from `git diff --cached`; unstaged and untracked changes stay out of it, since the user chose what to stage, and the reply names that unstaged remainder, left as is. An argument that sets only the count or the message ("one commit", a fixed message) is not a scope: this step still applies. Skip step 3 (split by concern) and step 5 (per-group commits); step 4's style rules still shape the message.
3. **Nothing staged = split by concern.** Group changes into the smallest set of cohesive commits: one concern per commit. Untracked files show as `??` in status — include them.
   - Work from the `--stat` output; open a diff only where the intent is not clear from path and stat. **Never open generated or vendored content** — lock files (`package-lock.json`, `pnpm-lock.yaml`, `*.sum`), `dist/`, `*.min.js`, snapshots — classify those as `chore` by filename alone.
   - **A lock file goes in the commit that changed its manifest**, not in a `chore` commit of its own. When the same changeset touches a dependency manifest (`package.json`, `*.csproj`, `pyproject.toml`, `go.mod`), the lock beside it is part of that change: splitting them leaves the manifest commit with a lock that does not match it, and a checkout there fails a frozen-lockfile install. A lock changed with no manifest change in the set is a `chore` commit as above.
4. **Match this repo's style** from the recent-commits log (scope usage, casing, ticket references) inside the format rules below. The `<type>:` prefix belongs to the format, so it stays even when the log carries none. Observed: a repo whose history had no type prefixes produced unprefixed commits that the user then had to rewrite.
5. **Commit each group by its own paths, leaving the rest of the index alone.** Whenever this step commits groups itself — a split, or files `$ARGUMENTS` named — take the groups in dependency order and, for each one, `git add -- <its untracked paths>` (only those), then `git commit --only -m <message> -- <that group's paths>`. `--only` commits those paths as they stand in the working tree and leaves every other staged entry in the index untouched, so content the user staged beforehand neither rides into the group's commit nor is lost. Never `git reset` the index and never `git add -A` here.
   - **A file whose hunks belong to different concerns is staged by hunk, non-interactively.** `git add -p` and `git add -i` need a TTY and are unavailable to an agent. Take `git diff HEAD -- <file>`, cut it at its `@@` hunk boundaries into one patch per group — each part repeating every header line above the first `@@`, which is four lines for a modified file and more for an add or a rename — and `git apply --cached <part>` for the group being staged, then commit with a plain `git commit` — `--only` would take the whole working-tree file and undo the cut. That is safe only while nothing else is staged: when `git diff --cached` held entries before this run, a hunk split is not attempted and the fallback below applies. **Those parts live outside the working tree**: written inside it they appear as untracked files, which step 3 is told to include, and a stray patch lands in the commit. `git apply --cached --check` first; a part that will not apply means the cut landed inside a hunk, not that the file is unstageable. The fallback is the whole file in one commit, with the body naming the second concern it carries.
6. After committing, report the result (`git log --oneline -<n>`).

## Rules

- Write in English
- Only describe technical content
- Generate the message from the actual diff, not the file names alone
- No promotional or attribution blocks

### Format

Conventional Commits: `<type>(<scope>)!: <title>`, blank line, body, footer. A breaking change carries `!` after type/scope and a `BREAKING CHANGE: <description>` footer naming what breaks and the migration path.

- **Scope**: in a monorepo / multi-package repo, scope to the affected package or plugin (e.g. `feat(dev-workflow):`, `fix(sdd):`); omit when the change is repo-wide or spans many packages
- **Title**: imperative mood ("add" not "added"), lowercase first letter, no trailing period, under 50 characters
- **Body**: wrap at 72 characters; explain "what" and "why", not "how"; skip for self-explanatory changes

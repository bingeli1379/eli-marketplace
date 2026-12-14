# dev-workflow

Daily workflow skills for Claude Code and Codex.

## Install

For [Codex](../../README.md#codex), run `codex plugin add dev-workflow@eli-marketplace`. Select `$dev-workflow:handoff` and `$dev-workflow:sharpen` explicitly. Claude Code installation follows.

```
/plugin marketplace add bingeli1379/eli-marketplace
/plugin install dev-workflow@eli-marketplace
```

## Skills

### `/commit` — Commit Message Generation

Commits what you staged as one [Conventional Commits](https://www.conventionalcommits.org/) commit; with nothing staged, it groups every uncommitted change, untracked files included, into one commit per concern. It writes each message from the diff and runs the commit itself. When you name files or ask for a split, each commit takes only its own paths and anything else you had staged stays staged.

- Types: `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `style`, `chore`, `ci`, `build`
- Title: imperative mood, lowercase, under 50 chars, no period
- Body: explains "what" and "why", wraps at 72 chars, skipped for self-explanatory changes

### `/release` — Release Changelog & Version Bump

Detects the current version from project files (package.json, csproj, pyproject.toml, etc.), compares changes since the last release, generates a [Keep a Changelog](https://keepachangelog.com/) entry, bumps the version, and commits.

- Multi-package repo: releases every package with unreleased work a user would notice (unless named, one whose commits are all ones the changelog leaves out, such as tests, CI or docs, is reported and skipped), each with its own bump, changelog and commit; pass package names to restrict it to those, and one you name with nothing to release is reported and skipped. It prints the plan before writing anything and does not wait for a confirmation
- Auto-determines bump level: major (breaking), minor (feat), patch (fix/refactor); a `0.x` package shifts down one level (breaking → minor, feat → patch), and a package never released before, or whose version on disk was raised by hand above its last tag, keeps the version on disk
- In a repo whose version lives only in git tags, it creates the `v<new>` tag on the release commit (not pushed)
- Changelog written from end-user perspective
- Internal refactors, CI tweaks, dependency bumps are omitted unless user-facing

### `/write-pr` — Pull / Merge Request Description

Writes the title and description for a pull request or merge request from the branch's commits and diff, as a one-minute briefing for a reviewer.

- Title: Conventional Commits, matching the repo's recent style
- Body sections: Why, What changed, Scope (always, including what it leaves out), Tradeoffs, Blast radius, Verification
- Verification lists only runs that happened; a check that was not run is written `not run`
- Shows the text and stops; it opens the PR or MR only when you ask, with the tool that matches the `origin` remote (`gh`, `glab`, or an MCP for that forge), and never pushes
- Opens it only when the remote branch holds the commit the text describes; when the base has moved past the branch, Verification says whether the runs covered the merge CI will build

### `/sharpen` — Sharpen a Task

Rewrites a shallow or vague task prompt so it asks for deeper work, not wider scope. It answers four questions about the task (what a top professional would do that you did not ask, the rawest material to start from, the specific methods and tools, and what other than you or the model would show the result is right), then rewrites the prompt to ask for exactly that.

- Command-only: you invoke it, the model never selects it
- Takes the task as an argument, or your last request when empty
- Rewrites the prompt and stops; it does not do the task
- Choices that are yours stay open in the rewrite instead of being decided

### `/handoff` — Hand the Work to Another Session

Compacts the current session into `HANDOFF.md` at the top of the working directory, so an agent holding none of this conversation can continue the work, and one `rm` clears it when the work lands. For work that has to travel: another window, another repo, another harness, or a side task forked off while this session stays live. Not a replacement for `/compact`, which keeps the same thread.

- Command-only: you invoke it, the model never selects it
- Takes what the next session is for as an argument, and weights the file toward it
- Fixed sections, `已決定不做` among them — a closed decision left out reads as an open task and the next session re-derives it
- `還沒做` and `等你決定` are separate sections: the next session does everything in the first, and leaves the second for you
- Reads the file back as the next session would and fills what that reader would have to ask, up to 3 rounds
- Confirms before replacing an existing `HANDOFF.md`, and offers to `.gitignore` it

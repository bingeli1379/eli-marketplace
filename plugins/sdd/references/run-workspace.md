# Run Workspace

Where `/apply`, `/apply-all` and `/quick` commit. Each runs this once, after topology detection and before its first git write (the pre-lint commit), and ends in one of three outcomes: **stay** on the current branch, **enter** an existing worktree, or **create** a worktree from the default branch. Pre-lint and every dispatch after it run in the workspace it chose; grounding read before it came from the source checkout, which holds the same spec and config.

Why it exists: two runs in one checkout share one branch and one working tree, so the second run's per-group squash (`git reset --soft`) sweeps up the first run's commits. A worktree per change is what lets several runs proceed in one repo at once. Inside a run nothing changes: Phase 1 stays sequential single-writer on the chosen branch.

**Scope: single-repo only.** multi-repo and no-git keep their current branches exactly as `references/repo-topology.md` says, and sibling repos never get a worktree (that file › *Sibling repos are not on a branch you chose*).

## What the decision reads

- **The run's changes** — `/apply`: its one change. `/apply-all`: every change in the batch. `/quick`: none.
- **DEFAULT** — `git symbolic-ref --short refs/remotes/origin/HEAD` with `origin/` stripped. No such ref → the local `main` if it exists, else `master`, else none (the default-branch condition then never matches).
- **CURRENT** — `git branch --show-current`; empty output is a detached HEAD.
- **IN FLIGHT HERE** — one of the run's changes has `feature-spec/changes/<change>/tasks.md` in this working tree carrying an `<!-- apply-` run-state marker (`agents/orchestrator.md` › *Run-state markers*): this checkout is where that change already runs.
- **OCCUPIED** — some change outside the run's changes (for `/quick`, any change) has a `tasks.md` in this working tree carrying such a marker. An interrupted run and a live one read the same, and both mean this branch holds another change's commits, so both route out. The marker stays until `/complete` deletes that change's directory, which is when the branch is free again. `/quick` writes no marker, so a branch only `/quick` has used reads as free.
- **EXISTING** — another worktree of this repo (`git worktree list --porcelain`) whose branch is `<any type>/<change>` for one of the run's changes, or whose `feature-spec/changes/<change>/tasks.md` carries an `<!-- apply-` marker. Also a branch named `<any type>/<change>` with no worktree (`git for-each-ref --format='%(refname:short)' 'refs/heads/*/<change>'`). `/quick` has no change and never matches.

## Decision — first matching row wins

| condition | outcome |
|---|---|
| IN FLIGHT HERE, or CURRENT is `<any type>/<change>` for one of the run's changes | stay |
| EXISTING | enter it — its worktree, or for a bare branch `git worktree add <path> <branch>` first, the path built as in *Creating one* step 2, the path |
| CURRENT is DEFAULT, HEAD is detached, or OCCUPIED | create |
| anything else (the user's own branch) | stay |

The second row is what makes a re-run resume instead of forking: an interrupted `/apply` re-run from the default branch finds its worktree and continues there. A re-run of `/quick` has no identity and creates a fresh worktree.

## Creating one

1. **Name.** `/apply`: `<type>/<change>`, where `<type>` is the Conventional Commits type the change's work carries (the `conventional-commits` skill; `feat`, `fix`, `refactor`, `chore`, …), judged from `proposal.md`. `/apply-all`: `<type>/<first change in batch order>`. `/quick`: `<type>/<kebab-case slug of the task, at most five words>`. A name already taken by a branch gets `-2`, `-3`, … appended.
2. **Path.** `<main checkout>/.claude/worktrees/<last segment of the name>`, where the main checkout is the first `worktree` entry of `git worktree list --porcelain`.
3. **Base.** `git worktree add -b <name> <path> <DEFAULT>` — the local default branch, not `origin/…`, since a spec committed locally and not yet pushed exists only there. No DEFAULT → base on HEAD.
4. **Carry the spec** (`/apply`, `/apply-all`). For each of the run's changes whose `feature-spec/changes/<change>/` is absent in the worktree, bring the directory over from the source working tree, plus `feature-spec/config.yaml` when the worktree lacks it and the source has one. How depends on whether git tracks it in the source (`git ls-files --error-unmatch feature-spec/changes/<change>/proposal.md`):
   - **Tracked** (committed on the source branch) → copy it, then `git -C <path> add <the copied paths>` and `git -C <path> commit -m "docs: propose <change>"`.
   - **Untracked** (ignored, often by a global `feature-spec/` ignore, or not yet committed) → move the change directory into the worktree rather than copy it, and commit nothing. It exists only on disk, so a copy left in the source checkout carries no run-state markers and reads as a change never applied: once the worktree is gone, `/apply` from the source would run it again. `config.yaml` is copied, never moved, since every run reads it.
5. **Enter.** Load `EnterWorktree` (`ToolSearch` with `select:EnterWorktree`) and call it with `path: <path>`. Then `git branch --show-current` must print the name; anything else means the switch did not happen, so stop and say so rather than committing where you stand.

Entering an existing worktree is steps 4–5: a run interrupted between creating the worktree and carrying the spec leaves a worktree without it, and the re-run that enters it finishes the carry.

## Without `EnterWorktree`

Detected when `EnterWorktree` is neither in the tool list nor returned by a `ToolSearch` load — Codex has neither, and a harness may not expose it. The fallback depends on why the workspace was moving:

- **Create, and not OCCUPIED** (default branch or detached HEAD, nothing else running here) → `git switch -c <name>` in place, and say the worktree was skipped and why.
- **OCCUPIED, or entering an existing worktree** → switching this checkout would pull the working tree out from under the other run, so stop. When creating, run steps 1–4 first so the worktree exists. Then give the user the path and the command to rerun from a session started there. `/apply-all` stops before its first change.

## Announce

One line before the next step: `Workspace: <stay | entered | created> <branch> @ <path>`, and for created or entered, the row that chose it (`on default branch`, `checkout occupied by <change>`, `resuming <change>`).

When a worktree was created or entered and `git check-ignore -q .claude/worktrees/` fails in the main checkout, add one line saying the main checkout sees `.claude/worktrees/` as untracked, and that tools run from the main checkout over the whole tree (lint, test runners) will reach into it, so the user should add it to `.gitignore`. The workflow never edits `.gitignore`.

## What the workflow never does here

It never removes a worktree, deletes a branch, or merges one back. Worktrees and branches it created stay after the run, after `/complete` too; merging and cleanup are the user's.

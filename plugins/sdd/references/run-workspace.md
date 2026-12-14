# Run Workspace

Where `/apply`, `/apply-all` and `/quick` commit. Each runs this once, after topology detection and before pre-lint, and ends in one of three outcomes: **stay** on the current branch, **enter** an existing worktree, or **create** a worktree from the default branch. Pre-lint and every dispatch after it run in the workspace it chose; refresh earlier grounding from the chosen checkout if the spec, config or project guidance differs.

Why it exists: two runs in one checkout share one branch and one working tree, so the second run's per-group squash (`git reset --soft`) sweeps up the first run's commits. A worktree per change is what lets several runs proceed in one repo at once. Inside a run nothing changes: Phase 1 stays sequential single-writer on the chosen branch.

**Scope: single-repo only.** multi-repo and no-git keep their current branches exactly as `references/repo-topology.md` says, and sibling repos never get a worktree (that file › *Sibling repos are not on a branch you chose*).

## What the decision reads

- **The run's changes** — `/apply`: its one change. `/apply-all`: every change in the batch. `/quick`: none.
- **DEFAULT** — `git symbolic-ref --short refs/remotes/origin/HEAD` with `origin/` stripped. No such ref → the local `main` if it exists, else `master`, else none (the default-branch condition then never matches).
- **CURRENT** — `git branch --show-current`; empty output is a detached HEAD.
- **IN FLIGHT HERE** — one of the run's changes has `feature-spec/changes/<change>/tasks.md` in this working tree carrying an `<!-- apply-` run-state marker (`agents/orchestrator.md` › *Run-state markers*): this checkout is where that change already runs.
- **OCCUPIED** — some change outside the run's changes (for `/quick`, any change) has a `tasks.md` in this working tree carrying such a marker. An interrupted run and a live one read the same, and both mean this branch holds another change's commits, so both route out. The marker stays until `/complete` deletes that change's directory, which is when the branch is free again. `/quick` writes no marker, so a branch only `/quick` has used reads as free.
- **EXISTING** — another worktree of this repo (`git worktree list --porcelain`) whose branch is `<any type>/<change>` for one of the run's changes, or whose `feature-spec/changes/<change>/tasks.md` carries an `<!-- apply-` marker. Also a branch named `<any type>/<change>` with no worktree (`git for-each-ref --format='%(refname:short)' 'refs/heads/*/<change>'`). `/quick` has no change and never matches.

## Codex ownership

Resolve each candidate against `git worktree list --porcelain` in Step 1, before filtering tasks, reading dependencies or grounding. This lookup is read-only. Keep each change name with its absolute source path.

- A unique checkout with that change's apply markers owns it, even if another checkout contains an older tracked copy. Multiple marked checkouts → report the conflicting paths and stop.
- Without markers, read the local spec when present. For a missing local spec use the unique other checkout containing it, even before its first marker. Multiple worktree matches for a missing spec → report paths and stop. A named change absent everywhere is missing.
- For `/complete`, unmarked copies in several checkouts are ambiguous even when one is local. Stop before deleting anything. For batch commands check the final set (pending changes after filtering for `/apply-all`, frozen candidates for `/complete`) and stop before writes if they span checkouts.

## Decision — first matching row wins

On Codex use the resolved owner before this table. For a marked change or a missing local spec located elsewhere, **stay** if already there or **enter** its checkout. Otherwise use the table, including for a new local spec. For `/quick` go straight to the table.

| condition | outcome |
|---|---|
| IN FLIGHT HERE, or CURRENT is `<any type>/<change>` for one of the run's changes | stay |
| EXISTING | enter it — its worktree, or for a bare branch `git worktree add <path> <branch>` first, the path built as in *Creating one* step 2, the path |
| CURRENT is DEFAULT, HEAD is detached, or OCCUPIED | create |
| anything else (the user's own branch) | stay |

The EXISTING row makes a re-run resume instead of forking: an interrupted `/apply` re-run from the default branch finds its worktree and continues there. A re-run of `/quick` has no change identity and follows the current branch and occupancy rows.

## Creating one

1. **Name.** `/apply`: `<type>/<change>`, where `<type>` is the Conventional Commits type the change's work carries (the `conventional-commits` skill; `feat`, `fix`, `refactor`, `chore`, …), judged from `proposal.md`. `/apply-all`: `<type>/<first change in batch order>`. `/quick`: `<type>/<kebab-case slug of the task, at most five words>`. A name already taken by a branch gets `-2`, `-3`, … appended.
2. **Path.** `<main checkout>/.claude/worktrees/<last segment of the name>`, where the main checkout is the first `worktree` entry of `git worktree list --porcelain`.
3. **Base.** `git worktree add -b <name> <path> <DEFAULT>` — the local default branch, not `origin/…`, since a spec committed locally and not yet pushed exists only there. No DEFAULT → base on HEAD.
4. **Carry the spec** (`/apply`, `/apply-all`). On Codex verify the target per *Codex workspace* below. Preflight the entire batch before moving files. Use the original absolute source root for reads and the selected worktree for writes. Never replace an existing destination spec. Copy `feature-spec/config.yaml` if missing in the target and present in the source, even when the spec is already there. Never move the config.
   - For each missing destination spec, check `git -C "<source>" ls-files -- <change-dir>` and `git -C "<source>" status --porcelain --untracked-files=all -- <change-dir>`. Stop on a failed check, any staged or tracked change, or a mix of indexed and untracked files in the spec. Only `??` entries (or ignored files) with an empty index listing qualify for the untracked branch.
   - **Tracked and clean** → copy the committed spec paths, then `git -C "<path>" add -- <copied paths>` and `git -C "<path>" commit --only -m "docs: propose <change>" -- <copied paths>`. Keep unrelated staged paths out of the commit.
   - **No indexed paths** (including ignored specs) → move the change directory and commit nothing. A copy left in the source would lack run markers and could be applied again. If the source no longer exists, stop and report it.
5. **Enter.** On Codex bind the target per *Codex workspace*. On hosts with `EnterWorktree` instead, load `EnterWorktree` (`ToolSearch` with `select:EnterWorktree`) and call it with `path: <path>`. After `EnterWorktree`, `git branch --show-current` must print the name; anything else means the switch did not happen, so stop and say so rather than committing where you stand.

Entering an existing worktree is steps 4–5: a run interrupted between creating the worktree and carrying the spec leaves a worktree without it, and the re-run that enters it finishes the carry.

## Codex workspace

Bind the run to the selected checkout, even if the session's initial directory stays unchanged. For **create** use steps 1–5 above. For **enter** use the registered path and branch, then steps 4–5. If the spec is already at its resolved owner, do not copy or move it from the initial checkout. For **stay** use the current repo root. For `/complete` bind only an existing checkout, without creating a branch or carrying specs.

- Verify the canonical path and branch in `git worktree list --porcelain` against `git -C "<path>" rev-parse --show-toplevel` and `git -C "<path>" branch --show-current`. Check access to the target and its Git metadata before writes. Before the first mutation in an existing checkout, require `git -C "<path>" diff --cached --quiet` to succeed. Otherwise report the staged paths or Git error and stop without touching the index. Ambiguous, wrong branch or inaccessible → stop before mutation, name the candidates or blocked path and the reason. Never switch the source checkout as a fallback.
- From binding through cleanup, `cwd` in single-repo instructions means this absolute root. Set every shell call's working directory explicitly, use `git -C "<path>"` and absolute file paths, including for config, reports, tests, commits and squash. A shell `cd` does not persist. Pass the same root and branch to every worker and follow-up. Recheck before destructive operations and on resume. Rebind all repo-relative inputs, including paths gathered before the selection.
- If the runtime cannot target that root for the required operation, stop with its path and the command to resume there. Do not repeat the carry or run pre-lint in the source checkout.

## Without `EnterWorktree`

Only for other hosts without Codex workspace binding or `EnterWorktree`. Detect this before creating a worktree. The fallback depends on why the workspace was moving:

- **Create, and not OCCUPIED** (default branch or detached HEAD, nothing else running here) → `git switch -c <name>` in place, and say the worktree was skipped and why.
- **OCCUPIED, or entering an existing worktree** → switching this checkout would pull the working tree out from under the other run, so stop. When creating, run steps 1–4 first so the worktree exists. Then give the user the path and the command to rerun from a session started there. `/apply-all` stops before its first change.

## Announce

One line before the next step: `Workspace: <stay | entered | created> <branch> @ <path>`, and for created or entered, the row that chose it (`on default branch`, `checkout occupied by <change>`, `resuming <change>`).

When a worktree was created or entered and `git check-ignore -q .claude/worktrees/` fails in the main checkout, add one line saying the main checkout sees `.claude/worktrees/` as untracked, and that tools run from the main checkout over the whole tree (lint, test runners) will reach into it, so the user should add it to `.gitignore`. The workflow never edits `.gitignore`.

## What the workflow never does here

It never removes a worktree, deletes a branch, or merges one back. Worktrees and branches it created stay after the run, after `/complete` too; merging and cleanup are the user's.

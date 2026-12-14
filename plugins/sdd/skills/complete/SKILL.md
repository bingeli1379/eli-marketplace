---
name: complete
description: >
  Use when a change's implementation is finished and it should be closed out, or when
  every finished change should be cleaned up at once. Triggers on complete the change,
  close it out, wrap up, clean up finished changes, /complete, 收尾、這個 change 做完了、
  結案、清掉做完的 change.
user-invocable: true
argument-hint: "[change-name]"
---

Complete a change by confirming its tasks are done, deleting the change artifacts, and committing the cleanup.

This skill does **not** extract knowledge or maintain docs. Capturing what was learned and keeping project docs current is the project's own responsibility — use your own docs (CLAUDE.md, README, `docs/`) and whatever skills you prefer for that. `/complete` only finalizes and cleans up.

---

**Input**: Optionally specify a change name (e.g., `/complete add-user-search`). If omitted, auto-scan for all completed changes.

**Steps**

0. **Detect repo topology (first)**

   Load `${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md` and run its Step 0 detection. The mode decides three things: which repos Step 2's `SKELETON:` scan runs in, how Step 3 deletes (`git rm` in a repo, plain `rm` without one), and whether Step 4 commits — in the cwd repo for **single-repo**, nothing for **multi-repo** (the umbrella is never a git repo; the code commits already landed per child repo during `/apply`) and **no-git**.

1. **Select change(s) to complete**

   **Single-repo workspace.** When a named change is absent here or batch mode finds no changes here, look in `git worktree list --porcelain`. An untracked spec may have moved during `/apply`. Outside Codex, list matches in other worktrees with their worktree paths and stop so the user can rerun `/complete` there.

   On Codex in a single repo freeze the candidate names before changing checkouts: the explicit name, otherwise the local change directories excluding `archive/`, falling back to other worktrees only when none exist here. Resolve them per `${CLAUDE_PLUGIN_ROOT}/references/run-workspace.md` › *Codex ownership*. Stop on a missing named change. For a nonempty set bind only the resolved checkout per *Codex workspace* before counting tasks or checking completion. Never expand this set after binding.

   **If a name is provided:** Use that single change. Go to step 2.

   **If no name is provided (batch mode):**
   - Use the frozen set when defined, otherwise list all directories under `feature-spec/changes/` (excluding `archive/` if it exists)
   - If none exist, and no other worktree holds one (above), report error: "No active changes found."
   - For each change, read its `tasks.md` and count `- [ ]` vs `- [x]` under `## N.` group headings only — the `## 交付後由你執行` section is never counted, the same rule as `/apply` Step 5, Parse tasks
   - Collect changes where **all tasks are complete**: `tasks.md` exists, has at least one task, zero `- [ ]` remain, and its `/apply` run-state markers — the `<!-- apply-… -->` lines at the top of `tasks.md`, defined in `agents/orchestrator.md` › *Run-state markers (`/apply` only)* — say the run finished:
     - **`<!-- apply-done: phase3 -->` present** → finished; it qualifies.
     - **Some `<!-- apply-` marker but no `apply-done: phase3`** → a `/apply` run that stopped before its review or docs phase finished. It does not qualify; list it as `<name>: all tasks checked, review/docs not finished — /apply <name>`.
     - **No `<!-- apply-` marker at all** → implemented before `/apply` wrote markers; its review ran under that flow, so it qualifies on its checkboxes alone.
   - A change with **no `tasks.md`, or an empty `tasks.md` (zero tasks)**, does **NOT** qualify — it was never implemented (e.g. `/propose` crashed before writing tasks.md), and auto-deleting it would silently discard its proposal/design. Treat it as incomplete and never auto-delete it in batch mode.
   - If no changes qualify, report: "No fully completed changes found." and list each change with its status (e.g., `add-user-search: 3/5 tasks complete`, `draft-x: no tasks.md — not implemented`)
   - If one or more qualify, display them and proceed to complete **all** of them sequentially — steps 2–3 for each, then Step 4 once for the whole batch

   Batch mode does not ask whether to complete each qualifying change — it completes all of them. Step 3's uncommitted-directory guard still asks, per change, because it guards a delete.

2. **Check task completion status**

   Read `feature-spec/changes/<name>/tasks.md`:
   - Count tasks marked `- [ ]` (incomplete) vs `- [x]` (complete), scoped as in Step 1
   - Display: "Tasks: N/M complete"

   **If incomplete tasks found (only possible when name is explicitly provided):**
   - Display warning showing count and list of incomplete tasks
   - Use **AskUserQuestion** to confirm: "Complete with N incomplete tasks?" / "Cancel"
   - Proceed only if user confirms

   **If every task is checked and `tasks.md` carries some `<!-- apply-` marker but no `<!-- apply-done: phase3 -->` (Step 1's second case; only possible when name is explicitly provided):** `/apply` stopped before its review and docs phases finished. Use **AskUserQuestion**: "Review/docs not finished — finish with `/apply <name>` first?" / "Complete anyway". Proceed only on the second. A `tasks.md` with no marker at all is Step 1's third case and needs no question here.

   **Walking-skeleton residue gate (blocks completion):** search for residual `SKELETON:` markers in **tracked source only**. Use `git grep`, not plain `grep -r` — a recursive filesystem grep also hits `node_modules/`, build output, and vendored code, producing false blocks:

   The marker is a **code comment** by convention, so the scan excludes documentation (`*.md`) — otherwise a project that merely *documents* the `SKELETON:` convention in its own docs would be blocked forever, including this workflow's own docs:

   ```bash
   # single-repo (cwd is the repo)
   git grep -n "SKELETON:" -- . ':(exclude)feature-spec' ':(exclude)*.md'
   # single-repo, sibling-spanning change (a path in design.md `## Affected Files` resolves into a
   # sibling repo — repo-topology.md → "The detection reads cwd"): also run once per such sibling
   git -C <sibling-repo> grep -n "SKELETON:" -- . ':(exclude)*.md'

   # multi-repo: run per child repo THIS change touched (from tasks.md `<!-- repo: … -->`
   # annotations) — never scan untouched sibling repos, their markers are not yours
   git -C <repo> grep -n "SKELETON:" -- . ':(exclude)*.md'
   ```

   **no-git mode** (Step 0 detected no repo): fall back to `grep -rnI "SKELETON:" . --exclude="*.md" --exclude-dir=feature-spec --exclude-dir=node_modules --exclude-dir=dist --exclude-dir=build` (`-I` skips binaries), and say in the report that the scan is best-effort because there is no index to scope it.

   **Attribute each hit to a change before blocking on it.** The working tree is shared, so a raw hit may belong to a *different* in-flight change — blocking `<name>` for someone else's placeholder is wrong. Ownership is decided from two sources: the files in this change's `design.md` `## Affected Files` (always available), plus the files touched by its own commits — which requires a commit range, derived as follows:

   ```bash
   # single-repo: /propose Step 10 (Commit spec artifacts) committed exactly "docs: propose <name>" — that is the change's start
   CHANGE_BASE=$(git log --format=%H --grep="^docs: propose <name>$" -1)
   # contamination check: any OTHER change proposed after this one shares the range
   OTHERS=$(git log --format=%s "$CHANGE_BASE"..HEAD --grep="^docs: propose ")
   [ -n "$CHANGE_BASE" ] && [ -z "$OTHERS" ] \
     && git log --name-only --pretty=format: "$CHANGE_BASE"..HEAD | sort -u
   ```

   - **Anchor found AND range uncontaminated** → union those paths with `## Affected Files` and attribute against the union.
   - **Range contaminated** (`OTHERS` non-empty — another change was proposed after this one, so `CHANGE_BASE..HEAD` also contains ITS commits) → the range cannot be attributed to `<name>` alone. Fall back to `## Affected Files` alone, exactly as below. Using the contaminated range would pull a sibling change's placeholder into this change's scope and block a change that is actually finished — the precise failure this attribution exists to prevent.
   - **Anchor NOT found** — the propose commit was amended/rebased away, `/propose` ran in **no-git**, or this is **multi-repo** (`/propose` commits nothing at the umbrella, and child repos carry no change-named marker, so no honest per-repo range exists) → attribute on `## Affected Files` **alone**.

   Whenever you fall back (not found OR contaminated), say so in the report: `ℹ SKELETON 歸屬僅依 design.md Affected Files（<找不到 commit 錨點 | 範圍含其他 change>）`. Never widen instead — no timestamps, no whole-branch history. An over-wide range attributes other changes' placeholders to this one and blocks completion wrongly.

   Then:

   - **Hit inside this change's scope** → this change is **unfinished regardless of checkbox state**. Report every residual location (`file:line`) and **stop**: do not delete artifacts, do not commit. Tell the user which harden tasks are effectively incomplete and to finish them (`/apply <name>`) before re-running `/complete`. This is not overridable by confirmation — a checked-off `tasks.md` with live `SKELETON:` markers is exactly the failure mode the gate exists to catch.
   - **Hit outside this change's scope** → do NOT block. Report it as an informational note naming the file and, if identifiable, the other change that owns it.

   In **batch mode**, apply the same attribution per change: a change with in-scope residue is skipped and listed with its residual count; the others still complete.

   **If no tasks.md exists (or it has zero tasks):** the change was never implemented — deleting it discards its proposal/design work. Use **AskUserQuestion** to confirm: "No tasks.md — delete un-implemented change `<name>`?" / "Cancel". Proceed only if the user confirms. (In batch mode this path is unreachable — such changes were already filtered out in Step 1.)

3. **Delete change artifacts**

   **First establish that this change's directory is committed as it now stands** — `git status --porcelain -- feature-spec/changes/<name>/` in the repo that carries it (the cwd repo in single-repo). **Any untracked or modified path in that output means this `rm` is its last moment.** **No repo to ask — multi-repo (the umbrella is never a git repo) or no-git mode — makes the whole directory uncommitted by definition**, so treat it as the same finding rather than as a check that passed. Either way, use **AskUserQuestion** — copy the directory somewhere durable first, or delete anyway — and delete only on the second.

   **Then print `tasks.md`'s `## 交付後由你執行` section verbatim, before the `rm`.** It holds the work only the user can perform (`propose` → Step 7e, tasks.md) and it is the one part of the directory that is still *outstanding* rather than a record of what happened — deleting it silently is how a pending deployment or approval stops existing. Nothing gates on it; it is printed so the user leaves with it in hand. Absent, print nothing.

   Three reasons the directory routinely holds evidence no commit contains, all of them by design elsewhere in the workflow:
   - `tasks.md` carries `/apply`'s implementation record — measured results, tasks it marked un-executed and why, divergences it found between `design.md` and what the code turned out to be — and those annotations land *after* the Phase 1 checkbox commit.
   - `reviews/` is written in Phase 2, after the checkbox commit that stages `reports/`, and Phase 2 has no commit of its own unless a reviewer found something to fix — so a clean review round leaves every reviewer report untracked.
   - Multi-repo was never committable at all — the umbrella is not a repo, Step 4 skips the commit, and no child repo carries the directory.

   **Test the directory's current state, not whether a path has history**: `git log -- <path>` passes as soon as any commit touched a file, which the checkbox commit guarantees while everything appended since is still uncommitted.

   ```bash
   # a repo carries the directory, fully committed
   git rm -r -q feature-spec/changes/<name>
   # a repo carries it, and the user chose to delete over uncommitted files: force, then clear what git does not track
   git rm -r -q -f feature-spec/changes/<name> && rm -rf feature-spec/changes/<name>
   # no repo carries it (no-git, or multi-repo)
   rm -rf feature-spec/changes/<name>
   ```

   `git rm` deletes and stages in one step and leaves every file recoverable from history (observed: a permission policy refused `rm -rf` on the change directory mid-run, and `git rm -r` went through). Delete the leftovers below the same way — `git rm -r` for a tracked path, `rmdir` for an empty untracked one. A directory `git rm` emptied is already gone, so skip it.

   After deletion, check remaining state:
   - If `feature-spec/changes/` is now empty (no more active changes):
     - Also delete `feature-spec/changes/` directory itself
     - Delete `feature-spec/specs/` and `feature-spec/archive/` if they exist (legacy — nothing in the workflow writes them now)
   - **Always keep** `feature-spec/config.yaml` — it is reused by future `/propose` and `/quick`.

4. **Commit the cleanup**

   **Multi-repo and no-git**: skip this step — there is no repo to commit in, and the `rm` in Step 3 is enough. Otherwise stage the cleanup (deleted change files) and commit in the cwd repo:
   - Single change: `chore: complete <change-name>`
   - Batch mode: `chore: complete <name1>, <name2>, ...`
   - Do NOT push to remote — only commit locally.

5. **Display summary**

   **Single change:**
   ```
   ## Change Complete: <change-name>

   **Tasks:** N/M complete <✓ | ⚠ completed with M−N open, confirmed by you>
   **Cleaned up:** feature-spec/changes/<name>/ deleted
   ```

   **Batch mode:**
   ```
   ## Batch Complete

   Completed N change(s):

   | Change | Tasks | Cleaned Up |
   |--------|-------|------------|
   | add-user-search | 5/5 ✓ | ✓ |
   | fix-login-bug | 3/3 ✓ | ✓ |

   Skipped M change(s):
   - refactor-auth: 2/4 tasks complete
   - add-export: 4/4 tasks, 2 SKELETON: markers left (`/apply add-export`)
   - draft-x: no tasks.md — not implemented
   - add-audit-log: all tasks checked, review/docs not finished — /apply add-audit-log
   ```

# Repo Topology

Shared rules for how the sdd workflow adapts to **single-repo** vs **multi-repo** working directories. `/propose`, `/apply` (and `/apply-all` through it), `/quick`, `/complete`, `/review`, `/research`, and `/setup` load this file at Step 0 and follow it. Both modes implement via **sequential single-writer** (writes serialized on one branch); the only structural difference is that multi-repo may run groups in *different* child repos in parallel.

---

## Step 0 — Detect topology (run once, at the start)

Run from the current working directory (cwd):

```bash
ROOT=$(git rev-parse --show-toplevel 2>/dev/null || true)
if [ -n "$ROOT" ]; then
  echo "single-repo"        # cwd is inside a git repo → operate on that repo
else
  # cwd is not in any git repo → look for child repos (immediate children only)
  CHILD_REPOS=$(for d in */; do [ -e "${d%/}/.git" ] && echo "${d%/}"; done)
  if [ -n "$CHILD_REPOS" ]; then echo "multi-repo"; else echo "no-git"; fi
fi
```

- **single-repo** — cwd is within a git repo (at its root or below). The original mode. Everything (git ops, `feature-spec/`) happens against that one repo.
- **multi-repo** — cwd is NOT in a git repo, but has one or more immediate child directories that are git repos. Each child repo is an independent project; a change may span several of them.
- **no-git** — cwd is not in a repo and has no child repos. **Everything runs** — artifacts are written and code is implemented exactly as usual; only the four git-dependent steps are skipped: per-task commits, squash, resume-by-reconcile, and the cleanup commit. Say so once, and tell the user they commit afterwards. It is not a read-only mode.

Child-repo detection is **immediate children only** — nested repos deeper in the tree are out of scope. Announce the detected mode (and, in multi-repo, the list of child repos) before proceeding.

### The detection reads cwd; the change may not live there

The three modes above are a fact about **where you are standing**, and that is not the same question as **which repos the change touches**. `/apply` and `/quick` are the ones that hit this, because by then `tasks.md` names real paths: cwd sits inside one repo, so detection says single-repo, while some of the task groups target *sibling* repos the detection never looked at. Measured: a change whose `feature-spec/` lived inside one repo had four of its five groups targeting three siblings; single-repo mode has no path for that, and the whole cross-repo half of the run had to be improvised.

**So after detecting the mode, check it against the work.** Take the file paths in `tasks.md` (`/apply`) or the paths you are about to edit (`/quick`) and resolve each to its owning repo. When every path lands inside the cwd repo, the detected mode is right and you continue. When some do not, **stop and tell the user before dispatching anything** — this is a scope fact they own, and the two readings produce materially different runs:

- **Sibling-spanning** — proceed across the siblings, applying the multi-repo rules below (one group per repo, `git -C <repo> …`, groups in different repos may run in parallel). `feature-spec/` stays where it already is, inside the cwd repo, rather than moving to an umbrella; it is planning state for the change, not for any one repo. The other repos' commits carry no `feature-spec/` files.
- **This repo only** — run the groups that live here and leave the rest for a separate run, saying plainly which groups you are not running and why.

Ask with the consequence attached, the way `/propose`'s Step 6e (the chain message) asks: name the sibling repos you found and what each unrun group would leave undone. **Do not resolve it by picking the reading that needs no question** — the cost of guessing wrong is a half-implemented cross-repo change with no record of which half.

**Unattended (`/apply-all`) there is nobody to ask, so the reading is fixed: this repo only.** Run the groups that live here, record the change as paused with the unrun groups and their sibling repos named, and let the batch continue. Sibling-spanning is never taken unattended, because it needs a branch in each sibling that only the user can create or authorise.

**Sibling repos are not on a branch you chose.** A sibling routinely sits on its default branch, and `/apply`'s Step 3 chooses a workspace for the cwd repo only (`references/run-workspace.md`) — it never creates or switches a branch in a sibling. So committing group work into a sibling means **either** the user creates the branch first **or** they authorise you to create one, and you ask for that in the same message as the scope question rather than discovering it at dispatch time. Never commit onto a sibling's default branch on your own judgement.

---

## Where `feature-spec/` lives

Always at **cwd**:
- single-repo → inside the repo (version-controlled with it, as today).
- multi-repo → in the umbrella folder at cwd, which is never itself a git repo (Step 0 reaches multi-repo only when cwd is inside no repo). It holds only the cross-repo planning artifacts (proposal / design / tasks / specs). It does **not** hold any sub-repo's code.

---

## Grounding (`config.yaml`) — per project, optional, never auto-generated downstream

`config.yaml` is always a **per-project, optional** artifact living inside a repo at `<repo>/feature-spec/config.yaml`. There is no multi-repo config.

- single-repo → read `feature-spec/config.yaml` if it exists; else scan the code.
- multi-repo → for **each repo the change touches**, read `<repo>/feature-spec/config.yaml` if it exists; else scan that repo's code. Never generate config for a repo here — only `/setup`, run inside a repo, creates one.

What config uniquely adds over a code scan is the **vetted `hard_rules`** (confirmed by the user during `/setup` SCAN). Without config, those are unavailable for that repo; everything else (stack, layers, entry points) is recoverable by scanning.

---

## Per-task repo binding (multi-repo only)

Every task targets file paths. The **owning repo** of a task is the child repo whose directory is a prefix of the task's paths.

- **A task group never spans repos.** Group tasks so each group lands entirely inside one repo — that keeps each group's commit atomic within its repo.
- A logical change that crosses repos splits into **one group per repo**, ordered by dependency: the repo that defines a shared contract (API, schema, shared type) goes first; consumers follow. This is the contract-first ordering `/propose` already uses, applied across repos.

---

## Git operations per mode

After workspace selection, the single-repo cwd below is the bound worktree root, including on hosts whose process cwd stays in the initial checkout.

| Operation | single-repo | multi-repo |
|---|---|---|
| Phase 1 implementation | sequential single-writer on the branch `references/run-workspace.md` chose | sequential within each child repo (`git -C <repo> ...`); groups in *different* child repos may run in parallel, since separate repos are already isolated working trees |
| Per-group commit + in-place squash | in the cwd repo | in the group's target child repo |
| `tasks.md` checkbox commit (one `chore: mark phase 1 tasks complete` after the last group, not one per group) | commit in the cwd repo alongside the code | write each group's checkbox update to `tasks.md` on disk as it completes and leave it uncommitted — the umbrella is not a repo. The on-disk `tasks.md` + each child repo's code commits together ARE the durable resume state; do not attempt to commit `tasks.md` into a child repo (it lives at the umbrella, not inside any repo). |
| Resume / reconcile (interrupted run) | read `tasks.md` from the repo; reconcile each pending task against the cwd repo's `git log` | read `tasks.md` from the umbrella cwd on disk; reconcile each pending task against the `git log` of its **owning child repo** (`git -C <repo> log`), since each group committed inside its own repo |
| `/complete` artifact cleanup commit | commit the `feature-spec/` deletion in the cwd repo | code commits already landed per child repo during `/apply`; `/complete` deletes `feature-spec/` with a plain `rm` and commits nothing (the umbrella is unversioned scratch) |

All other `/apply` mechanics (dependency-ordered groups, in-place squash, Phase 2/3 reviewers, retry loop) are unchanged — they just operate within whichever repo the group is bound to. No worktree is used inside a run in either mode; single-repo may move the whole run into one before it starts (`references/run-workspace.md`).

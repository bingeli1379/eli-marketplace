---
name: improve-skill
description: Use when ANY asset shipped by a plugin you maintain in a LOCAL marketplace/plugin repo — a skill, an output style or persona, an agent, a hook, a template — misbehaved, missed a case, never triggered when it should have, or felt clunky while you used it during real work in ANOTHER project, and you want to feed that back into its source instead of working around it again. Triggers on improve, refine, patch, or fix a skill you just used, feed a problem back into a skill, look back over what this session used and find what to improve, 檢討剛剛用的 skill, 找看看有什麼要改進的, 有什麼可以優化的, 把要優化的都列出來, skill 該觸發卻沒觸發, or /improve-skill with or without a target. NOT a criteria audit of a prompt file you have not just used in anger, and NOT a prune of what a stronger model no longer needs.
---

# Improve Skills from Real Usage

Feed real-usage problems back into your own skills: you used a skill you maintain in **another project**, it did something wrong, you handled it and finished — this skill turns that into a fix to the skill's **source** in whichever local repo owns it.

**Scope — this skill does exactly ONE thing: patch the target's source in the local working copy of whichever repo owns it, and the regression checks that guard it (step 3, locate the source).** It does NOT commit, push, bump a version, write a changelog entry, or reinstall the plugin. Those are your follow-up steps; step 7, hand off, states the one case where the version and the changelog land here after all.

---

**Input**: Name the target(s) via `$ARGUMENTS` (a `plugin:skill` reference, a bare skill name, a `<plugin>:<style>` output-style id, a persona / voice name, or a plugin name) and/or describe the problem. **Neither given selects the session sweep** — a bare `/improve-skill`, or an open ask to find what could be improved with no target or problem named: the targets are every maintained asset this session used, plus each missed trigger (step 0a, which target), and every one of them is reviewed. There is no confirm gate: the run decides, edits, and reports what it decided (step 4, rank the changeset).

**Steps**

0. **Preflight — identify the target and resolve ITS local source working copy (do this FIRST)**

   The target source may be outside the current working directory, and different targets may live in different local repos. Resolve in two parts, in order:

   **0a. Which target → which plugin/marketplace.**
   - Take the target from `$ARGUMENTS` or the accompanying Codex message excluding the invoking skill mention. If only a problem is described, infer the target from this session's usage.
   - **In the session sweep, the targets are an inventory of every plugin-shipped asset this session used** — each skill invoked, each agent dispatched, the active output style, each hook whose output appeared — plus each maintained skill the work called for that never loaded (a missed trigger, defined in step 1, capture the usage problems), across the whole conversation, not only the last turn, and excluding this run of `/improve-skill` itself; a compacted stretch counts through what its summary records. Step 1, capture the usage problems, walks that inventory and step 7, hand off, reports against it.
   - Determine the owning plugin + marketplace. A skill lives at `plugins/<plugin>/skills/<name>/`. On Codex use the session skill path and `codex plugin list --json` (enabled installed entries only) for ownership, including non-skill targets. Without the CLI use session evidence and the local source checks below. On Claude Code grep the install paths in `~/.claude/plugins/installed_plugins.json` (whose keys are `<plugin>@<marketplace>`), or the cache under `~/.claude/plugins/cache/<marketplace>/<plugin>/…`, for `skills/<name>/SKILL.md`. A `plugin:skill` reference already tells you the plugin. Agents (`agents/*.md`) and references (`references/*.md`) belong to the same plugin.
   - **The target need not be a skill.** Anything a plugin ships is fair game when that is what misbehaved: an **output style** (`output-styles/*.md` — named by its `<plugin>:<style>` id, and the thing to grep for when the user names a persona or voice rather than a skill), a hook (`hooks/`), an agent, a template, or `config/`. Resolve the owning plugin the same way, using the host-specific lookup above, then treat that file as the target everywhere below.

   **0b. Resolve the marketplace's LOCAL source working copy** — the git repo you version-control and push, **never** the installed cache under `~/.claude/plugins/cache/…` or the Claude-managed clone under `~/.claude/plugins/marketplaces/…` (both auto-overwritten on update). Candidates, most direct first: an absolute repo path in `$ARGUMENTS`; the current repo if it contains the target; on Codex a local `marketplaceSource.source` with `sourceType: local` or the user's `AGENTS.md` (exclude Codex cache and managed marketplace clones even when they contain Git metadata); on Claude Code a pointer in the user's `~/.claude/CLAUDE.md` — match by which repo owns the skill, since the pointer may describe the repo by the skills it hosts and the marketplace's *registered* name can differ from the directory name; a working copy whose `origin` matches the registered Git source (Codex `marketplaceSource.source` or Claude `~/.claude/plugins/known_marketplaces.json`), searched under the user's known project roots — **name in one line which root(s) you will check; never blind-scan the disk**. **A candidate is the source when** `git -C <candidate> rev-parse --is-inside-work-tree` succeeds AND the target file exists under it (`<candidate>/plugins/<plugin>/skills/<name>/SKILL.md`, or the `output-styles/` / `agents/` / `hooks/` / `templates/` path for a non-skill target); the file check is authoritative — remote URLs drift, the on-disk file does not. **None found → STOP and ask (AskUserQuestion)**: supply the absolute path, or skip that target; suggest recording the path in the host’s user guidance. **In the session sweep, an inventoried asset with no local source is dropped without asking** — a built-in or third-party asset is not the user's to patch — and step 7, hand off, lists it as skipped.

   Everything below targets the confirmed repo (call it `<repo>`) via absolute paths or `git -C <repo>`.

   **`<repo>` is per target, not per run.** One run's targets routinely resolve to different repos (a public marketplace and a private plugin repo), so resolve `0a` and `0b` for each target independently and carry every step below **per repo** — its conventions from `0c`, its edits, its validation, its handoff line — never a path, convention, or script from one repo applied to another.

   **0c. Load the maintenance conventions of EVERY `<repo>` you are about to edit, before editing anything in it.** A repo may keep its authoring rules *outside* the edited files so those stay free of authoring meta; the target file will not restate them.
   - Read applicable `AGENTS.md` files, `<repo>/CLAUDE.md` (and `<repo>/plugins/<plugin>/CLAUDE.md` if present) — repo structure, sync obligations, version-bump rules, language conventions.
   - Find that repo's maintenance skills and read the `SKILL.md` of any whose frontmatter `description` covers the file you are about to change (a maintenance skill for that plugin's persona, data, or prompt files). Follow it for the edit. **Look in both the live and the tracked location** — `<repo>/.claude/skills/`, `<repo>/.agents/skills/` (deduplicate symlinks), and any committed `skills/` directory that is NOT the plugin's own shipped `plugins/<plugin>/skills/` (a maintainer kit parked under the plugin it serves). The live directory is routinely git-ignored and holds symlinks into that committed source, so an absent or empty `.claude/skills/` is not evidence the repo states no conventions.
   - **Read them as files, do not try to invoke them.** They are project-level skills of a *foreign* repo, so they are not registered in this session — `/<name>` will not resolve. Load the file with Read and comply with its content.
   - If such a skill covers the target and contradicts your instinct for the edit, **it wins**.

1. **Capture the usage problem(s)**

   Gather concrete evidence of what went wrong in use — from THIS session (the output you had to correct, a case it didn't handle, a workaround, a retry, a fact the user supplied by hand that an available tool could have fetched) plus anything the user describes from an earlier one. Per problem: which target (per 0a), the exact symptom, and the correct behavior.

   **The bound is every use of every target, not the first finding.** Walk each target through each time it fired this session: what it instructed, what the run actually did, and every point where the user corrected the output, a step was retried, redone by hand or worked around, an instruction was not followed, or a fact the user supplied by hand that an available tool could have fetched. Record a verdict per target — its problems, or clean with what that rests on; step 7, hand off, reports it. No concrete evidence for any target → nothing to refine; report the verdicts and the skipped assets, and stop.

   **A maintained skill the work called for that never loaded is a target too (a missed trigger).** Its evidence is one concrete moment: the user did by hand, or asked in their own words, what a skill in the session's available catalog is for, and that skill stayed unloaded. Record the phrasing the user typed, in the language they typed it. The fix is the `description`'s trigger surface only, held to the catalogue read in step 5, apply to the working copy; a skill that loaded and misbehaved is an ordinary target above.

2. **Classify each problem**

   - **Target deficiency** — the target's own instructions led to the bad result → fixable here, for every asset type 0a admits (a persona that talked wrong is this, not a preference).
   - **Durable personal preference** — how *you* like to work → memory or a `CLAUDE.md`, not an edit to the target. **Test it before routing it here**: how *the skill* should behave for every future run is a target deficiency.
   - **One-off / user error / environment quirk** — skip.

   Keep only target deficiencies backed by concrete evidence.

3. **Locate the source + ownership guardrails**

   Map each target to its file in `<repo>`: `<repo>/plugins/<plugin>/skills/<name>/SKILL.md` (or `agents/*.md`, `references/*.md`, `output-styles/*.md`, `hooks/*`, `templates/*`, `config/*`). Then:
   - Edit the **working copy** at `<repo>`, never the installed cache or the marketplace clone.
   - **Apply whatever `0c`, load the maintenance conventions, turned up.** A maintenance skill's authoring rules govern this edit — where a new rule belongs, whether to merge into an existing one instead of appending, what must not change, which mirror files have to move together. Do not fall back to your own instinct because the target file itself says nothing.
   - **A deficiency a script can detect is fixed in the repo's structure or lint script, not in prose.** When the defect is a deterministic property of files (a name that does not match its directory, a path that resolves to nothing, a value over a harness limit, a registration missing from a manifest), extend that repo's structure or lint script (the one step 6, validate the edits, runs) so the next occurrence fails, and run it against a copy that reproduces the defect to see it fail. A repo with no such script gets the prose fix. A sentence nobody is obliged to re-read does not stop a repeat; prose is for what no check can see. Observed: a second marketplace manifest drifted from the first with nothing complaining, until the structure script began failing on the mismatch.
   - **Only edit skills the repo authors itself.** If the owning repo tracks upstream-synced skills (e.g. a `SOURCES.yaml` that marks a skill `repo: <url>`), do NOT rewrite its body — a sync would clobber it. Its frontmatter `description` IS safe to edit (sync preserves local frontmatter) if the fix is a trigger-wording tweak. Prefer changing what the repo owns (an agent, a workflow-core skill, an original skill).
   - **Never add a hard cross-plugin / cross-marketplace dependency** — a path into another plugin, or a step that cannot finish when it is absent. A named Skill-tool load guarded by an absence plan is not that, and is allowed; the owning repo's own convention file settles which it wants.
   - **Reproduce each target deficiency before changing the target.** Use a deterministic check first, including the failing copy above for structure defects. For model behaviour, read the catalogue in step 5, apply to the working copy, before writing a case. Where the repo supports evals, reuse or add a minimal read-only case under *If the plugin ships eval cases*. Strip private data from fixtures. For model cases run the target repo's `scripts/run-evals.sh <plugin>/<case>` (or `cross/<case>`) from that repo when present. Use a fresh absolute `EVAL_OUT` directory per repo, version and retry. Keep the baseline for comparison. Set `EVAL_ENGINE` to the current session’s engine. If the runner is absent, use only a documented equivalent for that engine. Never switch providers on failure. Keep the inputs, check and baseline result for step 6, validate the edits. If the check passes, verify it exercises the reported symptom. If reproduction is unavailable or inconclusive, proceed with the evidenced fix and mark the regression unproven.

4. **Rank the changeset, then act on it**

   Rank the changeset; each item:
   `<repo> · <repo-relative file> · what went wrong in usage (the evidence) · the edit · why it fixes it`

   **Then apply it — the same policy `/review-skill` follows** (its step 7, fix and sweep): a directly-fixable item you fix, a judgement call is *yours* — apply what you would recommend and record the call. Stop only for what the user alone can answer. **A constraint you proposed earlier in this conversation is not their requirement**; if the fix needs it dropped, drop it and report that as one of the calls.

   Show the ranked list as part of step 7's report, alongside the calls you made — not as a gate before step 5 (apply to the working copy).

5. **Apply to the working copy**

   **Before writing any prose edit, read `${CLAUDE_PLUGIN_ROOT}/references/authoring-rules.md` — use Read with `allow_large` when supported, otherwise read in bounded chunks through EOF. Never rely on a truncated preview** — the same catalogue step 6's audit measures the edit against, and the rules that bite hardest are invisible from the file being edited (which frontmatter flag a behavior change needs, what a description may hold). Where the conventions loaded in `0c` conflict with it, they win.

   Make the edits at `<repo>`. For any item classified as a preference in step 2, write the memory / suggest the `CLAUDE.md` line instead of editing the target.

6. **Validate the edits — compose the existing audits, do not re-implement them**

   Validate the changed files at `<repo>`, **one invocation per repo** — each audit reads the cwd's git state and each repo has its own conventions and verdict. **Caveat: `/review-skill` assumes the cwd IS the repo under audit and uses its `git diff` to find what changed; from another project its auto-detect points at the wrong repo and `git diff HEAD -- <foreign-path>` may error.** Drive it explicitly:
   - `/review-skill` — pass the changed files as explicit paths and tell it what you changed; if it needs a diff, have it use `git -C <repo>`. Pass `--report-only`: its fixes have to land in **one** changeset — yours — since only this skill sees every repo the run touched and owns the step 7 report. Its `### 待修` entries are your work items: carry every one back into step 5 and fix it; its `### 我做的抉擇` entries are recommendations — apply them, and fold them into your own report. **That report is an input, not the run's answer**: once it comes back, act on it as above, and end only on step 7's handoff, never on the report shown as the reply. Observed: the inline review's report was emitted as the final answer, and its `待修` were never fixed.
   - The repo's structure/lint script (e.g. `scripts/check-structure.sh`), run directly — it derives its repo root from its own location, so the cwd does not matter. **Each touched repo's own script, over that repo only.** Skip if absent.
   - Only in a Claude session with its CLI available, run `claude plugin validate <plugin-root>` for every edited plugin. Otherwise use the repo's existing manifest and YAML checks where available, continue with the other checks and name the missing validation in step 7, hand off. A line-based structure check alone cannot establish valid YAML.

   **Route by what the target actually is.** The prompt audit covers prose. Structure and manifest checks cover both branches.
   - **Prose targets** — anything a model is steered by, whatever directory it sits in: `SKILL.md`, `agents/*.md`, `output-styles/*.md`, `references/*.md`, `templates/*.md`, a bundled `config/*.md`, a plugin-level `CLAUDE.md`, eval prompts and graders → `/review-skill` as explicit paths.
   - **Non-prose targets** (`hooks/*` scripts, machine-readable `config/*.json` / `*.yaml`, generated data) → never the prompt audits; validate by their own nature — the repo's structure/lint script, a syntax check (`bash -n` for a shell hook, a JSON/YAML parse for data), `claude plugin test <plugin-root>` only in Claude with its CLI available and `tsc` when available against the engine's type declarations for a mod's hooks module (the file `hooks.json` names under `modules`; the type check catches a wrong result shape the other two pass), and the conventions from `0c`. State in the step-7 report which validation ran and which was skipped, with the reason.

   Re-run each available check from step 3, locate the source, with the same inputs and check adjacent behaviour. For evals keep the model and graders fixed and apply the catalogue's *If the plugin ships eval cases* repeat and routing rules to both versions. An empty selection, infrastructure error or missing failing baseline leaves the regression unproven.

   Fix anything the applicable checks flag and re-run them until they pass, at most 3 rounds; a NOTE is not a flag. What still fails after the third round goes into step 7's handoff as unresolved, with the check's output.

7. **Hand off (do NOT commit, push, release, or reinstall)**

   Report **the per-target verdict from step 1, capture the usage problems** (every target reviewed, problems or clean; in the session sweep, also each asset dropped at step 0b, resolve the local source), **the ranked changeset from step 4** (each item with its usage evidence), **the before/after evidence or why the regression remains unproven**, **the calls you made** (what you picked, what you rejected), **any check still failing after step 6's third round**, with its output, and the `<repo>` path(s). **Group the handoff by repo — one block per touched repo, its own files and its own four steps**, since each repo has its own git history and plugin install:
   - commit from that repo (or `git -C <repo> …`);
   - when the target's behavior changed, hand the release over by name: `dev-workflow`'s `release` skill owns the version bump and the changelog entry. Bumping either here leaves that skill nothing to release, so its own work never runs — baseline detection, the parallel-manifest lockstep, the sweep for other changed packages. **Absent** (that plugin is not installed, or the repo has no release flow) → bump the version file(s) and prepend the changelog entry here, and say in the handoff that you did;
   - `git push` in that repo;
   - reinstall / update that repo's plugin so the fix goes live.
   Flag explicitly: **the fix is NOT active in the current environment until that reinstall** — the running copy still comes from the old installed cache.

## Guardrails

- **Generic "this could read better" improvements are `/review-skill`'s job, not this** — every edit traces to step 1's usage evidence.
- **A target file carrying no authoring meta is a deliberate choice** — do not "restore" a pointer, a sync note, or a rule reminder into it; the owning repo keeps those in its maintenance conventions (step 0c).
- **Report language: Traditional Chinese** (technical terms, file names, and labels stay English).

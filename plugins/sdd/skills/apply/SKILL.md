---
name: apply
argument-hint: "[change-name] [dev-mode]"
description: >
  Use when the user wants to start, continue, or resume implementing a proposed
  spec change — implement this change, apply it, pick up where it stopped,
  開始實作、繼續實作、接著做、apply 這個 change、跑 apply、中斷了繼續.
user-invocable: true
---

Implement tasks from a spec change. Reads all spec artifacts, prepares context, then **becomes the orchestrator** — the main Claude assumes the orchestrator role directly so the user can interact naturally via chat.

Specs are the single source of truth. If specs are incomplete, suggest running `/validate` first.

---

**Input**: Optionally specify a change name (e.g., `/apply add-user-search`). If omitted, auto-detect. An optional `dev-mode` token may appear anywhere in the arguments (e.g., `/apply add-user-search dev-mode`) — see Step 1 for parsing rules.

**Steps**

0. **Detect repo topology (first)**

   Load `${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md` and run its Step 0 detection. Announce the mode and, in multi-repo, list the child repos. Every git operation below follows the per-mode rules in that file:
   - **single-repo** — all git ops target the selected workspace after Step 3, the cwd repo until then. The steps below are written for this mode.
   - **multi-repo** — bind each task group to its target child repo by file path (a group never spans repos). Run the sequential single-writer implementation and commits **inside that child repo** (`git -C <repo> ...`); groups in different repos may run in parallel. `feature-spec/` stays at cwd.
   - **no-git** — warn that commits cannot run; implement directly and let the user commit.

1. **Select the change and parse mode flags**

   **Mode flag parsing**: split arguments on whitespace. If any token equals `dev-mode` (case-insensitive), set the internal `DEV_MODE = true` flag and remove the token from the argument list. The remaining tokens go through normal name resolution. `DEV_MODE` defaults to `false` — the retrospective section in Step 9 is suppressed unless `DEV_MODE = true`. Plugin authors invoke with `dev-mode` to surface lessons-learned; end users get a clean report by default.

   On Codex in a single repo read `${CLAUDE_PLUGIN_ROOT}/references/run-workspace.md` › *Codex ownership* now. Resolve the selected change before Step 2. For an owner elsewhere run Step 3 first, then Step 2 in that checkout and continue at Step 4. A missing named change stops here.

   If a name is provided (after stripping `dev-mode`), use it. Outside Codex a named change absent from `feature-spec/changes/` here may live only in its own worktree — an untracked spec is moved there when the worktree is created — so in single-repo, look it up as `references/run-workspace.md` › *EXISTING* before reporting it missing, and when found, run Step 3 (choose the workspace) now, then Step 2, then continue at Step 4 — Step 3 does not run twice. Otherwise:
   - List directories under `feature-spec/changes/` (excluding `archive/`)
   - Auto-select if only one active change exists
   - If multiple, use **AskUserQuestion** to let the user choose
   - If none exist here, in single-repo mode check this repo's other worktrees (`git worktree list --porcelain`) for a `feature-spec/changes/<name>/tasks.md` with a `- [ ]` left or an `<!-- apply-` marker short of `apply-done: phase3` — an untracked spec moved into its worktree leaves nothing behind. If matches exist, on Codex select the sole pending change or ask which one when several exist, then follow the named-change path above. On other hosts name each match with its worktree path and stop: rerun `/apply <name>` to resume it. No matches → report error: "No active changes found. Run `/propose` first."

   Always announce: "Implementing change: **<name>**" (and append "(dev-mode)" when the flag is set, so the user can confirm parsing).

2. **Read all context files (grounding)**

   Follow `${CLAUDE_PLUGIN_ROOT}/references/grounding.md` — consult any project-knowledge skill for the working repo(s), read the curated context below, and resolve external facts with available lookup tools rather than guessing (you carry the tools the worker agents lack; resolving their `NEEDS` is your job — Step 7).

   Read these files from `feature-spec/changes/<name>/`:
   - `proposal.md` — scope and capabilities
   - `design.md` — technical decisions and approach
   - `tasks.md` — implementation checklist
   - `specs/*/spec.md` — all capability specs (acceptance criteria)

   Also read `config.yaml` — `lint_commands` plus the `architecture` block (pattern, layers, entry_points, hard_rules). Forwarded to every worker agent in Step 7 so they make changes in the right place and respect `hard_rules`, together with the agent-facing doc paths found per `grounding.md` → *The three grounding sources*, item 2. Config is **per-project**, so where it lives depends on the mode (`${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md`):

   - **single-repo** — `feature-spec/config.yaml`.
   - **multi-repo** — there is no umbrella config. Read `<repo>/feature-spec/config.yaml` for **each child repo this change touches**, and in Step 7 forward each repo's own config to the agents bound to that repo. Never forward one repo's config to an agent working in another.

   `config.yaml` is optional — skip silently if missing (project may not have run `/setup`).

   **Staleness check (cheap, non-blocking)**: when config.yaml is present, test that its `architecture.layers` / `entry_points` paths still resolve on disk. If some do not, warn once (`⚠ config.yaml may be stale — N paths missing (<list>); consider re-running /setup`) and proceed with what resolves. Never auto-edit config or block.

   **If any required file is missing** (proposal, design, tasks, or specs):
   - Show which files are missing
   - Suggest: "Run `/validate <name>` to check completeness, or `/propose` to generate missing artifacts."
   - Stop.

   **Spec drift check (cheap, non-blocking)**: the spec may have been written long before this run, and the worker agents dispatched in Step 7 cannot see that. Two cheap signals — warn once, then proceed:

   - **Age**: `git log -1 --format=%cr -- feature-spec/changes/<name>/`. Report it only when it is ≥ 14 days, or as context alongside a structure hit. Skip when there is no git — and in **multi-repo** that includes the usual case where `feature-spec/` sits at an umbrella cwd that is not itself a repo. Never substitute a child repo here: `feature-spec/` does not live in one, so `git -C <child> log` would return nothing and read as a false "very old".
   - **Structure**: from `design.md` `## Affected Files`, take **`### Files to Modify` only** and test each backticked path on disk. Do NOT scan `Files to Create` (absent by definition — scanning it false-positives on every fresh spec) or `Files to Delete` (absence means the deletion already landed). `tasks.md` carries no file paths, so there is nothing to scan there. Skip this signal silently when `## Affected Files` or that subsection is absent — the sub-headings are optional in the template. **Multi-repo**: resolve each path against its owning child repo (the same path→repo binding Step 0 uses), not the umbrella cwd.

   If either signal fires, warn once and continue: `⚠ spec may be stale — last updated <age>; N of M "Files to Modify" paths missing (<list>); confirm before continuing or re-run /propose`

   **This check itself never edits and never blocks** — dispatching against a stale design is the risk being surfaced, and the call is the user's. (Step 5a's reconcile does legitimately write `- [x]` back to `tasks.md`; that is a separate mechanism and is unaffected by this rule.) Environment drift is already covered by the config.yaml staleness check above; do not duplicate it. Task-completion drift (a `- [x]` whose commit is gone) is deliberately NOT checked: Step 5b (squash un-squashed per-task commits) strips task-number prefixes, so a healthy completed group has no numbered commit to find and the check would fire on every clean run.

3. **Choose the workspace**

   **single-repo**: read `${CLAUDE_PLUGIN_ROOT}/references/run-workspace.md` now and run it for this change; it holds the stay / enter / create decision, how a worktree is created and entered, and its fallback without `EnterWorktree`. It binds every later step to the announced workspace before Step 4, pre-lint.

   Phase 1 is **sequential single-writer on that branch** — agents commit directly there, one group at a time, and the orchestrator squashes each group in place (`git reset --soft`). (See `orchestrator.md` Phase 1.)

   **Multi-repo mode**: each child repo stays on its current branch (`run-workspace.md` covers single-repo only); the single-writer rule applies inside each child repo (`git -C <repo> ...`). Groups bound to *different* child repos may run in parallel because separate repos are already isolated working directories; groups within one repo stay sequential. **No-git**: nothing to choose.

4. **Pre-lint and commit (clean slate — runs in background)**

   In **no-git** mode (Step 0), skip this entire step — there is no repo to commit the cleanup to.

   First, check `${CLAUDE_PLUGIN_ROOT}/company-conventions.md` for pre-lint skip rules. A matching rule drops only the matched tooling's entries from `lint_commands` (e.g. `dotnet format` in a .NET project); skip this entire step silently only when no entry remains.

   **Multi-repo**: there is no umbrella `feature-spec/config.yaml` (per `${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md`, config is per-project only) — use the per-repo `lint_commands` already read in Step 2 for **each child repo this change touches**, and run + commit that repo's lint inside it (`git -C <repo> ...`). A touched repo with no config gets no pre-lint.

   Otherwise, if `lint_commands` are configured (read in Step 2):
   1. Run all lint commands **in the background** (`run_in_background: true`) to fix any pre-existing formatting issues
   2. **Do NOT wait for lint to finish** — proceed to Step 5 (parse tasks) immediately
   3. **Before Step 5b (squash un-squashed per-task commits)** — Step 5's first git write, and 5c measures the branch right after it — check if lint has completed. Only Step 5's reads and 5a's `tasks.md` edit may overlap lint; a squash committing, or a baseline measured, while lint is still rewriting the tree records a state that is neither before nor after it:
      - If lint produced changes: stage **only the paths lint modified** and commit with message: `chore: pre-lint cleanup before apply`. **NEVER `git add .` or `git add -A`** — `orchestrator.md` Phase 1 step e states that rule and its reason, and it binds here too. In particular never stage anything under `feature-spec/`: Step 5a's `tasks.md` reconcile is deliberately left uncommitted at this point, waiting for the orchestrator's own Phase 1 checkbox commit, and sweeping it in here both mislabels it as lint cleanup and leaves that commit with nothing to record.
      - If lint is still running: wait for it to finish, then commit if needed
      - If no changes, skip silently

   This ensures agents start from a clean state without blocking the orchestrator's preparation work.

5. **Parse tasks, detect interrupted state, and show progress**

   Parse `tasks.md`:
   - Identify task groups (## headings) and their agent mapping
   - Count total tasks, completed (`- [x]`), and pending (`- [ ]`)
   - **Count only checkboxes under a `## N.` group heading.** A `## 交付後由你執行` section (written by `/propose` → Step 7e) holds work only the user can perform — deployments they trigger, approvals they give, credentials only they hold, judgements about how something renders — as plain `- ` bullets, deliberately outside the numbering. It is never counted, never dispatched, and never marked complete by this workflow; it is carried verbatim into the final report's handoff block (Step 9). Folding it into the denominator reports a finished change as incomplete, which is what the section exists to prevent.
   - **Every task complete — each `- [x]`, or a `- [ ]` the user skipped (`<!-- skipped: … -->`)**: read `orchestrator.md` › *Run-state markers* now and act on the state its three-way list names. Done (no marker at all, or `apply-done: phase3`) → congratulate, suggest `/complete <name>` to confirm and clean up, and stop. Unfinished (any `apply-` marker without `apply-done: phase3`) → do not close it: carry on through Steps 5–7, where the orchestrator dispatches nothing for Phase 1 and resumes at the phase that list names.

   **Detect and recover interrupted state** (runs every time, not just after crashes). **Multi-repo**: each group committed inside its own child repo, so run the `git log` reconcile (step a) against each pending task's **owning child repo** (`git -C <repo> log`), and read tasks.md from the umbrella cwd on disk — see `${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md`. **No-git**: skip this whole recovery block (there is no history to reconcile against).

   a. **Reconcile tasks.md with git history FIRST — before any squash**: For each pending task (`- [ ]`), search `git log --oneline` for its task number, matching the number as a **whole token** — the per-task commit description begins `<type>[optional scope]: 1.1 …`, so anchor on the colon before the number and the space after it: `git log --oneline -E --grep='^[a-z]+(\([^)]*\))?!?: 1\.1 '`. A trailing space alone does not do it — `feat: 11.1 x` contains `1.1 `; the leading anchor is what keeps `1.1` from matching `1.10`, `1.11`, or `11.1`. If a matching commit exists, mark the task `- [x]` in tasks.md. Report: `"Recovered N tasks from previous interrupted run"`. This MUST run before step b: squashing (step b) strips the task-number prefixes this reconcile depends on, so reconciling after squashing would silently recover nothing and re-dispatch already-committed work. **A number alone is not proof the commit is this change's.** Task numbers restart at `1.1` in every change, so a per-task commit another change left unsquashed on this branch — one that paused mid-group — matches the same token. Before marking, read the matched commit's description against the task text: it must plausibly describe this task. When it does not, do NOT mark the task; list the commit under `疑似他 change 的 commit` in the progress display so the user can attribute it, and dispatch the task as pending.

   b. **Squash un-squashed per-task commits — completed groups only**: Run `git log --oneline` and look for task-number-prefixed commits (e.g., `1.1`, `2.3`) not yet squashed. For any group whose tasks are now **all** `- [x]` (after step a marked them), squash its adjacent per-task commits into one clean commit per group (`git reset --soft` + re-commit, no task numbers). Do **NOT** squash a group that still has pending tasks — leave its per-task commits intact so re-dispatch continues from committed work and a later reconcile can still match its numbers.

   c. **Verify branch health**: Run type-check and/or test on the current branch to establish the baseline error count before dispatching new agents. **Read the command's own exit status, not a pipeline's** — `npm run typecheck 2>&1 | tail -8` reports `tail`'s status, so a failing baseline reads as a clean one and every agent downstream is handed a number that was never measured. Measured: a baseline reported as `exit 0` was actually exit 2 with five errors, and it stood until an implementation agent re-ran the bare command on the base commit and contradicted it. If you pipe for readability, capture the status before the pipe (`set -o pipefail`, or run the command bare first). The same applies to any grep you draw a conclusion from: **a non-recursive glob (`<dir>/*.cs`) or a `-r` whose path argument does not cover the target is a search that never looked**, and "zero hits" from it is not a finding — one such grep in a real run nearly rewrote a rollback runbook to an environment-variable name that does not bind.

   Display:
   ```
   ## Implementing: <change-name>
   **Progress:** N/M tasks complete [recovered K from previous run]
   **Remaining groups:**
   - Backend - Search API (3 tasks)
   - Frontend - Search Page (5 tasks)
   ```

6. **Become the orchestrator**

   Read `${CLAUDE_PLUGIN_ROOT}/agents/orchestrator.md` to load the orchestrator role definition — read it every time, not from memory of an earlier change, because context may have been compressed since; its opening line has you load `agent-guidelines`. **You are now the orchestrator.** Do not spawn a separate orchestrator agent — you act as the orchestrator directly in the main conversation.

   This means:
   - The user can talk to you naturally at any time
   - You dispatch worker agents in the **background** (every Agent-tool subagent runs there)
   - You track progress and report back as agents complete
   - The user can ask for status, reprioritize, or give you new instructions mid-flight

   Announce to the user:
   ```
   Orchestrator ready. Dispatching agents now.
   You can talk to me anytime — ask for progress, reprioritize tasks, or adjust the plan.
   ```

7. **Dispatch worker agents (following orchestrator.md rules)**

   Follow the dispatch rules from `agents/orchestrator.md` (Spec-Driven Mode), but with these adaptations:

   **Agent Prompt Template** — compose each worker agent's prompt with:

   ```
   You are working on change "<change-name>", group "<group-heading>".

   ## Change Directory
   [absolute path of `feature-spec/changes/<change-name>/` — where this agent writes its report, per the reporting rule below]

   ## Your Role
   [Follow `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` → *Codex routing* on Codex. Claude Code auto-loads `subagent_type` — do NOT read/embed the agent file there. Only the absent-pack fallback embeds the tag's fallback brief into a `general-purpose` dispatch.]

   [orchestrator.md › Worker Dispatch Block, verbatim — Target Repo, Project Context, Project Docs, Lint Commands, Verification Commands, Instructions]

   ## Prior Groups' Codebase Notes
   [the `## Codebase Notes` section from the report of every group in THIS repo that has already reported, verbatim, each under its group heading. A group in a parallel batch gets the groups that reported in earlier batches and none of its own siblings, who have not reported when the batch goes out. Omit the whole section when that leaves nothing, the first group of a repo included. These are locations earlier agents in this run paid to find, not instructions — confirm a path still holds what the note claims before relying on it.]

   ## Full Design Context
   [complete design.md — so the agent understands the full picture even though it only implements its own group]

   ## Your Specs (Acceptance Criteria)
   [relevant spec files — only the ones relevant to this agent's tasks]

   ## Your Tasks
   [specific tasks from tasks.md for this agent's group only]

   ## Instructions (spec-driven additions)
   - The spec scenarios are your acceptance criteria.
   - Do NOT modify `tasks.md` — the orchestrator handles checkbox updates after squashing your work.
   - **A report carrying measured evidence, or naming a reading you took on an ambiguous requirement, goes in a file, not the reply.** Write the full report to `<the ## Change Directory path>/reports/<your dispatched name>.md`, creating `reports/` if absent, opening it with a `group: <group heading>` line and a `repo: <target repo>` line, and reply with the `DONE:` lines, any `NEEDS:` / `CONFLICT:` / `BLOCKED:` signal, any `MOCKED:` line (a completed task whose external dependency you stubbed — see *Signaling Unknowns* in `agent-guidelines`), and that path. The reply size limit cuts mid-table, and what it takes is the command output and the numbers the orchestrator triages on — four implementation-agent reports on one measured run were truncated, each costing a round-trip to ask for the missing half. This changes where the report is delivered, never what it contains. You inherit the session's permission mode, so the write can be refused: then reply with the full report inline, evidence first, and say the file was not written.
   - **The report carries a `## Codebase Notes` section — where things live, not what you did.** One line each: the file and symbol that owns a concern this group touched, a convention you had to read surrounding code to establish, and every place you searched that did NOT hold what you expected. The orchestrator forwards this section verbatim to the groups dispatched after you in this repo, so each location it names spares the next agent the same search and each wrong one sends that agent to the wrong file — name only what you actually opened. The diff already records what you changed; do not restate it here. Nothing worth a line (the group touched only files the design named, with no search) → write `無` under the heading rather than dropping it, so a reader can tell an empty search from a skipped section.
   ```

   **Verification-only groups** run as commands, not dispatches — `orchestrator.md` › *Dispatch in Spec-Driven Mode* holds that exception.

   **Dispatch rules:**
   - Phase 1 agents: use the **Agent** tool — **no `isolation` parameter**. Each group = one agent committing directly on the current branch; dispatch groups **one at a time** in dependency order (single-writer). **Multi-repo mode**: the Worker Dispatch Block's `## Target Repo` names the child repo the agent owns; its work and commits happen inside that repo (`git -C <repo> ...`). A group's files are all under one repo (enforced at task-grouping time). Groups bound to *different* child repos may be dispatched in parallel; groups in the same repo stay sequential.
   - Phase 2-3 agents: use the **Agent** tool (work directly on the current branch).
   - **Permissions are the session's.** On Codex use *Codex routing*. The Claude Agent tool ignores a `mode` parameter: every subagent runs in the background and inherits this session's permission mode, so pass none. A worker whose report write is refused replies with the report inline (the reporting rule in the template).
   - Give each agent a descriptive `name` (e.g., `"dotnet-search-api"`, `"vue-search-page"`)
   - Dispatch implementation/fix (write) agents **sequentially** — wait for one to commit before dispatching the next. Only the strictly read-only reviewers (Phase 2's review-engineer and security-engineer) are dispatched simultaneously; qa-engineer runs alone after them, because it mutates the tree to prove a guard fails, and exploratory-tester, when the change qualifies, alone after qa-engineer.
   - **Enforce analytical depth for reviewer agents only**: read `${CLAUDE_PLUGIN_ROOT}/references/reviewer-depth.md` and include its block verbatim in every `review-engineer` / `security-engineer` / `qa-engineer` dispatch — Phase 2 initial run AND all fresh-review retry rounds. That file also states the two things you must settle **before** dispatching — cross-repo questions, and asserting only what you verified — which are the dispatcher's, not the reviewer's. That file also names who must NOT receive it (Phase 1 implementation agents, Phase 2 fix agents, `performance-engineer`, `exploratory-tester`, Phase 3 technical-writer) and why; honor that exclusion. Naming the change directory in each reviewer's prompt and reading the `reviews/<agent>.md` it writes is `orchestrator.md` Phase 2's rule.

   **Handling a NEEDS return — every phase:** per `agents/orchestrator.md` → Phase 1 step b, *NEEDS*.

   **Phase execution (in order):**

   **Every phase is dispatched by default; skipping one is a decision you print, not a judgement you keep to yourself.** When you skip a phase or a reviewer (a config-only change with nothing for technical-writer, a change with no user-facing flow for qa-engineer), the Step 9 report carries one line per skip — which phase, and why — so the user can see what the run chose not to check. Phase 2's review-engineer + security-engineer are never skipped. The cost line in Step 9 is why this is a decision rather than a reflex: a version bump that landed 13 lines across 8 files once cost 10 dispatches over 46 minutes, most of them phases dispatched to confirm there was nothing to do.

   - **Phase 1 — Sequential single-writer development**: `orchestrator.md` Phase 1 (steps a–e).
   - **Phase 2 — Review + Security, then QA**: `orchestrator.md` Phase 2 — review-engineer + security-engineer in parallel, then qa-engineer alone. A change is NOT complete until its Fix → Re-verify Loop has exited. With no E2E specs and no user-facing flow, qa-engineer may be skipped — with the printed reason above.
     - **Exploratory testing**: exploratory-tester runs after qa-engineer when the change qualifies — `orchestrator.md` Phase 2, *Conditional exploratory-tester*, holds the gate, the briefing, and how its findings and spec gaps are handled.
     - **Reviewer context**: each reviewer's prompt includes the same grounding the implementers got — the full `feature-spec/config.yaml` (so `hard_rules` can be checked line by line), the agent-facing doc paths for the area under review, and `design.md` (so the **Reference implementation** named per group is the analog the conformance review diffs against). In multi-repo mode, pass the config(s) of the repos under review. Without this, review-engineer's Convention Conformance and hard_rules checks have nothing to anchor to.
     - **Cross-repo QA (multi-repo)**: when the change spans repos, tell qa-engineer it is a multi-repo change and pass `design.md`'s cross-repo integration points plus the relevant files from both the provider and consumer repos, so its Step 0 contract check can diff the seams.
   - **Phase 3 — Documentation**: After Phase 2 passes, dispatch technical-writer in background (on the current branch), or skip it with the printed reason when the change touches nothing a doc describes.

   If review, security, or QA fails, run `agents/orchestrator.md` → *Fix → Re-verify Loop* (its single home), then that file's Phase 2 fix-commit squash.

8. **Interactive control — respond to user messages**

   Per `orchestrator.md` › *Interactive control* — the commands, how a skipped task is recorded in `tasks.md`, and the announcements. "pause" ends in this skill's *On pause* report (Step 9).

9. **After all phases complete, verify and report**

   - **Re-read `tasks.md` from disk** (not from memory) and verify all completed tasks are checked `- [x]` — the orchestrator updates checkboxes after each squash, and this is the safety net for a run where one write was lost.
   - If any completed task was missed, update it now
   - **Verify commit history**: `git log --oneline <BASE_SHA>..HEAD`, `BASE_SHA` read from `tasks.md`'s `apply-base` marker (`orchestrator.md` › *Run-state markers*, which also holds the fallback when it is missing; one per child repo in multi-repo) — each commit should be a clean, single-concern conventional commit with no task numbers. The expected pattern:
     ```
     feat(search): add search API and service layer       ← group 1
     feat(search): add search page and composables        ← group 2
     test(search): add search E2E acceptance tests        ← group 3
     chore: mark phase 1 tasks complete                   ← one checkbox commit, after the last group
     fix: address review, security, and QA findings        ← phase 2 (if any)
     docs: update API documentation for user search       ← phase 3 (if any)
     ```
   - **Collect the readings the agents took without asking.** Read every report under `<change dir>/reports/` for where an agent chose one reading of an ambiguous requirement and said which (`agent-guidelines` → *Think Before Coding* requires the report to name it). The final status lists them, because the user was not asked and `reports/` is deleted at `/complete`.
   - Show final status:

   **On completion:**
   ```
   ## 實作完成：<change-name>
   **進度：** M/M 任務 | Code Review: [result] | Security: [result] | E2E: [result] | 探索: [<N> bugs · <G> spec gaps / 略過 / 不適用]
   **成本：** <D> 次派工 · <T>m · diff <F> 檔 / +<A>−<R> 行
   ### Commits
   [最終 commit 清單]
   ### 已完成任務
   [task list with checkmarks]
   ### 接下來由你執行       ← print whenever tasks.md carries a `## 交付後由你執行` section, an agent returned a `MOCKED:` line, or this run left a task un-executed; omit when there is none of the three
   [每一條：動作、在哪個環境或系統、怎麼判斷成功。tasks.md 那一節的內容逐條照搬，接著是每一筆 `MOCKED:` 的替換動作，最後列本次跑不動而留 `- [ ]` 的任務及其原因]
   ### 待你決定的規格缺口   ← print only when exploratory-tester reported a `spec gap` or an `unconfirmed` item; omit otherwise
   [每一筆：行為、在哪一頁、需要你回答的問題；unconfirmed 另列，標明只出現過一次]
   ### 代你做的選擇         ← print only when a report names a reading an agent took on an ambiguous requirement; omit otherwise
   [每一條：模糊處在哪、選了哪一種讀法、為什麼、寫在哪份 `reports/<agent>.md`]
   ### 未解決的 review 項目  ← print only when a finding stayed `unanchored` through every fix round (orchestrator.md › Fix → Re-verify Loop); omit otherwise
   [每一條：原 finding、哪個 reviewer、為什麼定位不到 — 可能仍是真的缺陷]
   ### 派工對象             ← print only when a tag more than one installed pack declares was picked, or a tag fell back to a general-purpose agent (`agent-routing.md` › *Stack packs*, *Dispatch protocol* step 3); omit otherwise
   [每一條：tag → 派給哪個 pack 或 fallback、為什麼挑它]
   ### 略過的階段           ← print only when a phase or reviewer was skipped (Step 7); omit otherwise
   [每一條：略過哪個 phase / reviewer、為什麼]
   ### 事後檢討            ← include this entire section ONLY when DEV_MODE = true; omit silently otherwise
   [執行過程中遇到的錯誤、意外狀況、手動介入]
   - 每個問題：發生什麼、根因、如何解決
   - 預防建議：針對未來任何人使用此 plugin 時可複用的通用做法（不要寫只適用本地環境的解法）
   - 若無問題：「乾淨執行，無問題。」
   執行 `/complete <name>` 確認並清理。
   ```

   **On pause:**
   ```
   ## 實作暫停：<change-name>
   **進度：** N/M 任務 | **問題：** <description>
   ### 剩餘任務
   [pending tasks]
   ### 事後檢討            ← include this entire section ONLY when DEV_MODE = true; omit silently otherwise
   [同完成格式 — 列出目前為止所有錯誤/問題]
   你想怎麼處理？
   ```

   **The `成本：` line prints on every run, `DEV_MODE` or not.** `<D>` is every Agent dispatch this run made, Phase 1 groups + reviewers + fix agents + technical-writer, counting each retry round's reviewers separately; `<T>` is wall-clock from the first dispatch; the diff figures come from `git diff --shortstat <BASE_SHA>..HEAD` in the repo that carries the change (each repo on its own line in multi-repo). Together they are the only place the pipeline's cost meets the size of what it produced — a version bump landing 13 lines across 8 files once cost 10 dispatches over 46 minutes, and nothing in the report said so, so nobody could weigh it. **This reports the cost; it never trims an acceptance criterion to lower it**, and a phase skipped for it is printed with its reason (Step 7). What it mainly feeds is the size judgement one level up (`skills/propose/SKILL.md` → Step 6c, *Assess size*), where a change this shape is routed to `/quick` before the pipeline ever runs.

   **Retrospective gating**: when `DEV_MODE = false` (the default), do not print the `### 事後檢討` heading or its body — drop the entire block. End users get a clean report; plugin authors re-run with `dev-mode` to surface lessons learned. This applies to BOTH completion and pause outputs without exception.

---

## Guardrails

- If a task genuinely cannot be implemented (missing dependency, unclear spec), skip it and flag it in the report — do not block the entire pipeline.

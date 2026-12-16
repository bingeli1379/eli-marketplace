---
name: review
description: >
  Use when you want a standalone, read-only review of existing code, a diff, an API/controller,
  a stored procedure, or a page — without changing anything, by lens (quality / security /
  performance / e2e / exploration) — 「用 sdd 審一下這支 API」「這個 SP 撐不撐得住」「幫我看這頁有沒有安全問題」
  「幫我亂戳這個流程找 bug」「做一下探索性測試」, exploratory testing.
  Also use when you have no specific target and want to know where the codebase is decaying
  ("哪裡爛了", 「架構健檢」, architecture health check). Read-only: no code edits, no commits.
  NOT a single-pass bug review of one diff — this dispatches one reviewer agent per lens.
user-invocable: true
argument-hint: "[target] [quality | security | performance | e2e | exploration | all]   — omit the target for an architecture health scan"
---

Standalone review entry point. Unlike `/quick` (a **change** pipeline that dispatches implementation agents and commits), `/sdd:review` is **read-only**: it dispatches one or more review-family agents against a target you already have, collects their findings, and stops. It never edits code itself and never commits — acting on findings is your call. **The one carve-out is Step 7, follow-up & fix handoff**: when you explicitly ask for a fix, it dispatches the owning specialist to make that fix, never on its own initiative and never by hand-editing in the main loop. Nothing else dispatches an implementation agent (for a multi-finding or cross-cutting change, use `/quick`).

Two entry conditions, same read-only contract:

- **You have a target** — the lens review below. Steps 1–7.
- **You have no target** — the **architecture health scan**: the codebase picks the target for you. Agents accelerate entropy as much as they accelerate features, so decay accumulates in places nobody thought to point at. See *Health scan mode*.

## Lenses

| lens | agent | reviews | not |
|---|---|---|---|
| `quality` | review-engineer | architecture compliance, code-level correctness, maintainability, patterns, over-engineering (reinvented stdlib / dead abstractions / needless deps — what to delete), change history & in-code constraints (does the change undo a deliberate past commit, or break a rule a comment states) | does not run tests, builds, or typecheckers to verify behaviour |
| `security` | security-engineer | vulnerabilities, OWASP, injection, authn/authz, secrets/config, dependency risks | does not judge performance/architecture |
| `performance` | performance-engineer | FE (CWV/bundle), BE (API/SP/query), data-scale capacity — **static, report-only** | does not run load tests/profilers; SP-internal tuning → DBA |
| `e2e` | qa-engineer | runs Playwright E2E against a spec's WHEN/THEN or supplied acceptance criteria | needs a runnable app + criteria; not for a bare SP/query |
| `exploration` | exploratory-tester | drives the running app black-box from a user-level briefing, charter by charter, hunting defects no scenario covers — **report-only** | needs a runnable local/dev app + a browser driver; never reads source; not for a bare SP/query |
| `all` | quality, security, performance, e2e | — | never includes `exploration`: it costs a live browser session per run, so it runs only when named or ticked |

## Steps

0. **Detect repo topology (first)**

   Load `${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md` and run its Step 0 detection. Announce the mode. In **multi-repo** mode, resolve the target to the child repo(s) that contain it; each review agent is bound to the repo holding its target (`git -C <repo> ...`).

1. **Resolve the target**

   Parse the first argument as the **target** — **except when it is a bare lens keyword.** If the first argument is exactly `quality` / `security` / `performance` / `e2e` / `exploration` / `all` and no other argument follows, the user named a lens and gave no target (`/sdd:review security`); treat this as the no-target case below and carry that lens into Step 2, determine the lens(es), as the chosen one. Do NOT resolve a lens keyword as a target — that sends the name-resolution branch below hunting for a symbol called `security` and it either finds nothing or locks onto an unrelated file.

   If no target is given, use **AskUserQuestion** to offer both entry conditions — do NOT silently demand a target, and do NOT silently start scanning:
   - *"(1) 我給目標"* → open-ended follow-up: a path/glob, a diff like `HEAD~3..HEAD` or `staged`, an API/controller, or a stored-procedure name. Continue with Step 2, determine the lens(es).
   - *"(2) 架構健檢 — 你去找哪裡爛了"* → jump to *Health scan mode*; Steps 2–7 (lens → follow-up) do not apply. **A lens carried in from a bare-keyword invocation is dropped here** — the health scan has no lenses, so do not invent a lens-filtered variant of it. Say so in one line when it happens (`架構健檢不分 lens，<lens> 先忽略`) rather than dropping it silently.

   Resolve the target to a concrete scope to hand each agent:
   - **path / glob** → those files
   - **`diff` / `staged` / `<base>..<head>`** → the git diff range (compute `BASE_SHA`/`HEAD_SHA`)
   - **a name** (SP, controller, endpoint, component) → `grep`/`Glob` to locate its definition **and** call sites; the scope is the definition plus the immediate callers
   - **a repo / directory** → that subtree. Do NOT push back on its size here and do NOT ask about narrowing — Step 5, dispatch the review agents, shards a large scope instead of skimming it, and owns the single decision about whether the shard count is too high to proceed silently. Just record the resolved file count.

2. **Determine the lens(es)**

   - **Lens given explicitly** in the args (`quality` / `security` / `performance` / `e2e` / `exploration` / `all`) → use it; `all` selects the four in the *Lenses* table's `all` row.
   - **No lens given** → auto-detect candidates from the target's nature and any phrasing the user added, then **confirm via AskUserQuestion** (multiSelect) with the detected lenses **pre-selected** so the full option list is always visible:

     | target signal | pre-select |
     |---|---|
     | `.vue` / page / component / route | quality, performance |
     | API endpoint / controller / minimal-api handler | quality, security, performance |
     | stored procedure / SQL / Dapper / EF query / repository | performance, quality |
     | auth / login / token / crypto / payment / PII | security (always), + quality |
     | batch job / data pipeline / pandas / FastAPI service | performance, quality |
     | user-facing flow with a spec present | + e2e |
     | user-facing flow with several steps, more than one role, money or quantity math, or state carried across pages | + exploration |

     Phrasing overrides signals: if the user wrote "效能 / performance / 撐不撐得住" → performance; "injection / 安全 / auth" → security; "亂戳 / 探索 / exploratory / 找 bug" → exploration; etc. Present the menu, dispatch what the user confirms. `exploration` is always in the menu; outside its row's signal or the phrasing, it is listed unticked.

   - **Default is NOT `all`** — pre-select only the most-implied 1–2 lenses (the exploration row's `+` adds to them). Running all four is opt-in (the user ticks them, or passes `all`).

3. **Ground each agent**

   For each touched repo, read `feature-spec/config.yaml` if present (forward it verbatim as `## Project Context`; `hard_rules` are binding); otherwise rely on a code scan. Find that repo's agent-facing docs per `${CLAUDE_PLUGIN_ROOT}/references/grounding.md` → *The three grounding sources*, item 2, and forward the paths governing each agent's scope as `## Project Docs`. Each dispatched agent's prompt MUST carry the **project-knowledge directive**: state its target repo name/key and instruct it to consult any available project-knowledge skill for that repo before reviewing. Name no specific skill; skip if none matches.

4. **Runtime gates (only if `e2e` or `exploration` is selected)**

   **e2e.** Before dispatching qa-engineer, check for (a) acceptance criteria — a spec under `feature-spec/changes/**/specs/**` covering the target, and (b) a runnable app + Playwright setup.
   - **No criteria** → **AskUserQuestion**: *"This target has no spec. Choose: (1) I'll give the expected behaviour now (ad-hoc WHEN/THEN — real acceptance); (2) smoke + existing-regression only (labelled NOT acceptance, no correctness guarantee); (3) skip e2e."* Do NOT let qa-engineer invent the intended behaviour and validate against its own guess.
   - **No runnable env / no Playwright** → report that e2e cannot run; offer to skip and proceed with the other lenses.

   **exploration.** exploratory-tester submits real forms in the app it is given, and it never reads source, so it needs the app and a briefing from you:
   - **A running app on a local or dev URL.** None running → report that exploration cannot run; offer to skip it and proceed with the other lenses. A URL that is not `localhost`, a loopback address, or a host the project's docs name as a dev environment → **AskUserQuestion** before dispatch, naming the URL and that the agent will create and change data there.
   - **A browser driver**: `playwright-cli` runnable (globally, or through `npx`, which needs network on first use), or Playwright MCP tools in this session. Neither → report that exploration cannot run, and that installing `@playwright/cli` enables it; offer to skip.
   - **Write the briefing now**, with the fields `agents/exploratory-tester.md` › *The briefing you are dispatched with* lists: Base URL, Accounts, Flows, Changed areas, Spec scenarios, Test data, Off-limits. Build it from the spec when one covers the target, from the running app, and from the user-facing surface of the target (its routes, pages and labels). Write pages, features and user steps, never file names, symbols or code: the agent is black-box by design, and an implementation detail in the briefing hands it the implementer's assumptions. Accounts and test data you cannot find in the project's docs or seed data → ask the user once, in one question. Off-limits always names every action in scope that cannot be undone (a real payment, an outgoing email, deleting shared data).

5. **Dispatch the review agents (read-only, parallel)**

   **5a — Decide the shard plan BEFORE dispatching anything.** It determines how many agents you dispatch, so settle it first; dispatching one agent per lens and *then* discovering the scope needed sharding wastes the whole round. Count the files in the resolved scope — for a diff range, `git diff --name-only BASE_SHA..HEAD_SHA`; for a path/glob or definition+callers, the resolved file list:

   | scope | dispatch |
   |---|---|
   | ≤ 15 files | one agent per lens over the whole scope — no sharding |
   | > 15 files | **shard**: split the scope, then dispatch one agent per (lens × shard) |
   | > 6 shards needed | shard and dispatch anyway — do NOT stop to ask. Announce the shard count in one line so the user can interrupt and narrow the target if they would rather not spend that many agents |

   **`exploration` is never sharded.** Its scope is the briefing, not a file set: one exploratory-tester per run, whatever the plan above says for the other lenses.

   **Why shard at all:** one reviewer told to cover a large scope exhaustively does not fail loudly — it quietly covers some files well and skims the rest, and the report looks complete either way.

   Sharding rules:
   - **Split by cohesion, not by count.** A shard is a module / directory / feature slice whose files are read together — target roughly 8–12 files, but never split a file away from the code it is tightly coupled to just to even out the sizes. Files that must be judged as a pair (a contract and its consumer, a resource file and its translations) go in the same shard.
   - **Every shard agent gets the full changed-file manifest** (paths only, all shards) plus its own shard's content. Without it a shard agent cannot tell "this caller was never updated" from "this caller is in another shard and was updated there", and invents contract breaks that do not exist.
   - **But it reports only on its own shard — with one carve-out.** Include verbatim: *"A file in ANOTHER shard is CONTEXT ONLY: a defect you notice there MUST NOT become one of your findings, because that shard has its own reviewer. A file that is in NO shard — outside the review scope entirely, e.g. an out-of-scope importer you followed — is different: nobody else will look at it, so report it under a clearly labelled `out-of-scope` heading rather than dropping it."* Without the fence the shards report each other's files and Step 6, triage, drowns in duplicates; without the carve-out a lens whose mandate reaches past the scope (review-engineer's importer/dependent scan) silently loses every finding it makes there.
   - **Name shards stably, hyphens only** (`review-security-api`, `review-quality-web`) — the Agent tool's `name` accepts letters, digits, `_` and `-`, so a colon fails the dispatch. Step 7's follow-ups (follow-up & fix handoff) route back to a specific shard agent via SendMessage.
   - **Sharding never narrows a lens's mandate.** performance-engineer's exhaustive memory-boundedness enumeration applies within each shard; the union across shards must still cover every data path in scope.

   **5b — Dispatch.**

   On Codex read `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` → *Codex routing* now for role loading, bounded batches and all follow-ups in this run.

   **Resolve this run's report directory first**, per `${CLAUDE_PLUGIN_ROOT}/references/reviewer-depth.md` → *Resolving the report directory requirement 4 routes to*, which holds the path, why it is resolved here, and the cannot-create branch. Create it before the dispatch. Took that branch → Step 6, triage, says the run was fileless.

   Then dispatch every agent in the plan (one per lens, or one per lens × shard) **simultaneously in one message per available batch** — exploratory-tester alone may wait, per its bullet below — in the background, each with a **stable descriptive `name`** (`review-security`, `review-perf`; sharded: `review-security-api`) and bound to its target repo and scope. Each agent's prompt MUST include:
   - The scope it owns (exploratory-tester: the briefing instead, per its bullet below) — the whole resolved target when unsharded (file list, or `git diff BASE_SHA..HEAD_SHA`, or definition+callers); its **own shard** when sharded, plus the full manifest and the reporting fence from 5a
   - `## Project Context` (config.yaml verbatim) when present, `## Project Docs` (the Step 3 doc paths, or "none found") + the project-knowledge directive — all three withheld from exploratory-tester, per its bullet below
   - **Hard read-only constraint**: *"Review and report ONLY. Do NOT edit any file under review, do NOT create commits, do NOT dispatch other agents. Your own report file is not covered by this ban — write it where this dispatch says."* **Say "any file" and the ban swallows the report too** — observed in `references/reviewer-depth.md`: a reviewer read a read-only dispatch as forbidding its report, replied inline, and the reply was truncated. **This constraint outranks `agents/qa-engineer.md`'s mutation mandate, and the cost is real**: proving a guard can actually fail means temporarily breaking the code it guards, which this contract forbids, so under `/review` the e2e lens verifies that the tests pass and **cannot** establish that any of them would fail if the behaviour regressed. Its report says so rather than implying coverage it did not measure. A run that needs kill power verified belongs in `/quick` or `/apply`, where the pipeline serializes the mutation safely.
   - **Analytical depth — `review-engineer` / `security-engineer` / `qa-engineer` only**: read `${CLAUDE_PLUGIN_ROOT}/references/reviewer-depth.md` and include its block verbatim in each of those dispatches. That file also states the two things you must settle **before** dispatching — cross-repo questions, and asserting only what you verified — which are the dispatcher's, not the reviewer's. **One copy per agent, so a sharded run carries it into every shard** — each agent then enumerates its coverage over its own shard, which is what stops a shard reviewer silently narrowing to whatever caught its eye. That file also names who must NOT receive it and why; `performance-engineer` and `exploratory-tester` are excluded there and get their own mandates in their bullets below instead.
   - **Where its report goes**: name this run's report directory in the dispatch. Requirement 4 of `references/reviewer-depth.md` routes `review-engineer` / `security-engineer` / `qa-engineer` to `<run dir>/reviews/<its dispatched name>.md`, and `agents/performance-engineer.md` → *Report Format* and `agents/exploratory-tester.md` → *Report Format* carry the same rule for those agents. Every reply then carries the verdict (`performance-engineer`: its count per capacity verdict; `exploratory-tester`: its counts of bugs per severity, spec gaps and unconfirmed items), the range it covered, a count per severity and that path — Step 6, triage, reads the scope line, the not-covered list and the findings from the files. **A fileless run names no directory**, and every reviewer, `performance-engineer` included, then replies inline, findings first.
   - exploratory-tester: the briefing from Step 4, runtime gates, in place of a file scope, and no file content. It also gets no `## Project Context`, no `## Project Docs` and no project-knowledge directive: those describe the code, and what it needs from them (a dev URL, seed accounts) already went into the briefing. When `e2e` was also selected, dispatch it only after qa-engineer has returned, and only on a `PASSED` verdict: both drive the same app and its data, so interleaved they corrupt each other's state, and a change whose specified scenarios fail is not finished, so exploring it mostly re-reports the same broken flow. On `FAILED` it is not dispatched, and its lens section says why. Without `e2e` it goes out with the other lenses. Its read-only constraint covers the repo; the data it creates through the app's UI is the lens working as designed.
   - performance-engineer: capacity analysis is **static**; output is a per-path verdict (SAFE / RISKY / WILL NOT SCALE, or `未評估` where a project `never-read` path blocked assessment). Its coverage rule — every data path in scope gets a verdict — is `agents/performance-engineer.md` → *Data-Scale & Capacity Analysis*.

   **Keep them alive while slots permit.** On Codex use *Codex routing* for capacity limits and recovery throughout steps 5–7. After they report, they stay backgrounded — follow-up questions and re-reviews go back to the **same** agent via **SendMessage** (its context, loaded skills, and the files it already read are intact), which avoids re-paying agent startup. Only spawn a fresh reviewer if its context was lost or the target changed substantially.

   You ARE the dispatcher — do NOT spawn the orchestrator, and do NOT run an automatic fix loop. There is no Phase 2/auto-fix/commit here.

6. **Triage, then consolidate and report**

   **Read every agent's report file before triaging.** The replies carry a verdict and counts, not the findings themselves. A file that is absent or unreadable, where the reply holds no full report either, is a **missing result**: its lens section below reads `未執行 — 報告未取得`, cite nothing from it, and never rebuild its findings from the counts.

   Before writing the report, load the **`review-triage`** skill (Skill tool) and run its gate over the union of all agents' findings: anchor check → falsification-only filter → root-cause dedup. It only ever drops findings the code **disproves**, downgrades unlocatable ones instead of deleting them, and logs every drop — read its guardrails before applying it.

   Then present one consolidated review. Do NOT change code or commit.

   ```
   ## Review: <target>
   **Lenses:** <list>   **Repo(s):** <list>   **Scope:** <files / diff range / definition+callers>
   **Shards:** <n shards, or 未分片>   **Reports:** <run dir path, or 無檔案 — inline 回傳>
   **Triage:** N reported → M reported (誤報 D · 合併 G 組 · 位置未確認 U)

   ### quality — review-engineer        [no findings / N findings / 未執行 — 報告未取得]
   ### security — security-engineer      [SECURE / N findings / 未執行 — 報告未取得]
   ### performance — performance-engineer [verdict table: SAFE/RISKY/WILL NOT SCALE/未評估, or 未執行 — 報告未取得]
   ### e2e — qa-engineer                 [PASSED / FAILED, plus SMOKE-ONLY when its scenario source says so / SKIPPED — no spec / 未執行 — 報告未取得]
   ### exploration — exploratory-tester   [N bugs · G spec gaps · U unconfirmed / 無發現 / 未執行 — e2e FAILED，修好後再跑 `exploration` / 未執行 — 報告未取得]

   ### 位置未確認 (unanchored) — 非 blocking
   - <finding> — reviewer 引用的位置對不上,問題可能仍成立但無法指向

   ### scope 外 (out-of-scope) — 非 blocking
   - `file:line` <finding> — 在 review 範圍外的檔案,reviewer 追 importer/dependent 時順手看到的

   ### Top recommendations (priority-ordered, advisory)
   - ...

   <details><summary>已濾除（誤報）D 筆</summary>
   - <finding> — 反證: `file:line` <the counter-evidence>
   </details>

   > 要追問或直接修嗎?跟我說要看哪項或改哪幾項 — 追問我問回原 reviewer,修我派對應 specialist。
   ```

   **Each lens section opens with that agent's scope line and its not-covered list** — what it was dispatched to read and what inside that it did not examine, ahead of everything else in the section, from the analytical-depth block it was dispatched with (5b); where the reviewer also loaded review criteria, those lines sit above their layout rather than displacing any of it. Drop them and a reviewer that skipped half its shard reads exactly like one that found nothing in it. A lens reading `未執行 — 報告未取得` has neither line to carry, and that label stands alone rather than being filled in from the reply's counts.

   **A reviewer that loaded review criteria hands you a section those criteria already laid out — reproduce it, do not reshape it.** Its counting lines, its item shapes, and its section order come through verbatim; rewriting them into this template's prose is the reflex a consolidation step has, and it is the one move that undoes what loading those criteria bought. What stays yours is the frame *around* the lens sections — the header, the `Triage:` counts, `位置未確認`, `scope 外`, and the recommendations — because those are cross-reviewer facts no single reviewer's criteria can see. A lens whose reviewer found no such criteria says so in one line and follows this template as usual, so the two cases stay distinguishable.

   Omit the `位置未確認`, `scope 外`, and `已濾除` sections when they are empty; keep the `Triage:` counts either way so a run that dropped nothing is visibly distinct from a run that skipped the gate. An unsharded run can also produce `scope 外` findings — a single reviewer following an importer past the scope hits the same case.

7. **Follow-up & fix handoff (stay conversational)**

   The reviewers are still alive in the background and the consolidated findings are in this conversation's context. Respond to the user without re-running the whole review:

   - **Follow-up question** ("explain finding 3", "is Y affected too?", "re-check after I edited X") → **SendMessage to the same reviewer** that produced it. Reuse its context while available. When the scope was sharded, route to the **shard** that owns the finding's file; a question about a file in another shard goes to that shard's agent, not to whichever one answered last. If a question spans shards, ask each owner and merge the answers.

   - **A finding was downgraded to `unanchored`** → SendMessage its reviewer with the quote it gave and ask it to re-locate or withdraw. Do not resolve it yourself by guessing which line it meant.

   - **A reviewer returns a `NEEDS:`** (it cannot verify a finding without an external fact — a production value, a cross-repo/service contract, live infra state): resolve it with whatever tools you have and **SendMessage the same reviewer** to finish that check (context intact); if unresolvable, surface it to the user and report the item as explicitly *unverified* — never let the reviewer guess. See `skills/agent-guidelines/SKILL.md` → *Signaling Unknowns*.

   - **"Fix N" / "改第 2 跟第 4 個"** → **always dispatch the owning specialist** (the `sdd-<stack>` engineer for the technology that owns the file, per `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` › *Dispatch protocol*), never edit the file yourself. The specialist loads its `skills:` preloads via the dispatch protocol and its agent file carries the stack detection and precedence rules; the main loop would have to borrow all of that by hand (`/quick`'s inline tier does exactly that, and it is the deliberate exception), and here the read-only contract is the point. Keep the specialist **backgrounded and alive while slots permit** so successive fix rounds reuse it via **SendMessage** instead of re-spawning.
     - Compose the fix prompt from the relevant finding(s) + scope + `## Project Context` + `## Project Docs`.
     - An exploration finding names a page and steps, not a file: locate the code behind that page (its route, the component and the endpoint the steps hit) before choosing the specialist, and hand that location over with the finding's reproduction steps.
     - This is the one place `/sdd:review` produces changes — and it does so by **delegating to a specialist**, exactly like `/quick`'s fix path. (For multi-finding or cross-cutting fixes, suggest `/quick "<summary>"` instead.)

   - **Re-verify a fix** → **SendMessage the original reviewer** ("the fix landed at <sha/files>, re-check finding N"); it re-reviews with its existing context. Stay read-only on the review side.

   Release remaining reviewers and fix specialists when the user ends the review session.

## Health scan mode (no target given)

Nobody points at the module that is quietly rotting — that is exactly why it rots. Here the codebase nominates its own targets, and the output is a **ranked shortlist of candidates to fix**, not a review of one thing.

Load the `codebase-design` skill and use its vocabulary throughout (**module / interface / depth / seam / adapter / leverage / locality**). Do not drift into "component", "service", or "boundary" — the shared language is what makes the candidates comparable to each other and to the architect later.

1. **Pick where to look — scope before you scan.** Deepening a module pays off only through *future* changes to it, so a beautiful refactor of code nobody touches returns nothing. Walk back a decent stretch of `git log --oneline --name-only` and let the **hot spots** — the files and directories that keep reappearing — pull your attention first. If the history is evenly scattered with no hot spot, widen the net and say so. **No history** (Step 0 found no-git, or a shallow clone) → scan the whole target, write `n/a — no git` in the report header's `commits` slot, and say the ranking carries no change-frequency signal. Read `feature-spec/config.yaml` (`architecture`, `hard_rules`) first if present; in multi-repo mode, run this per repo and keep the results separated.

2. **Explore for friction.** Dispatch the **Explore** agent over the hot spots. Do not go down a heuristic checklist — look for where the code *resists*:
   - Understanding one concept requires bouncing between many small modules.
   - A module is **shallow** — its interface is nearly as complex as its implementation.
   - Pure functions were extracted for testability, but the real bugs live in how they are called (no **locality**).
   - Tightly-coupled modules leaking across their seams.
   - Code that is untested because it is untestable through its current interface.

3. **Apply the deletion test to every suspect.** Imagine the module deleted. Does complexity *vanish* (it was a pass-through — the candidate is to remove it) or does it *reappear across N callers* (it was earning its keep — leave it alone)? A "yes, concentrates" is the signal worth reporting; anything failing this test is noise and does not go in the table.

4. **Report candidates, ranked.** Do not propose interfaces yet — this step surfaces *what* is worth fixing, not *how*.

   ```
   ## 架構健檢: <repo> — 掃描範圍 <hot spots / 全域> · commits <range>

   | # | 模組 / 檔案 | 現在的摩擦 | 改成 | 收益 (leverage / locality) | 強度 |
   |---|---|---|---|---|---|

   ### 最建議先動: #N — <one line why this one first>
   ```

   `強度` is `Strong` / `Worth exploring` / `Speculative`. Where a candidate contradicts an existing `design.md` decision or a `hard_rule`, surface it **only** if the friction is real enough to justify reopening that decision, and mark it `⚠ 與 <decision> 相衝 — 但值得重開，因為…`. Do not list every refactor a rule forbids.

5. **Hand off — do not start fixing.** Ask which candidate the user wants to pursue. A chosen candidate is an *idea*, not a change: send it to `/propose` (or `/quick` if genuinely small), where the interface actually gets designed. Health scan mode stays read-only like the rest of this skill — no edits, no commits, no implementation agents.

## Guardrails

- **Language**: all output in Traditional Chinese; code and comments in English.

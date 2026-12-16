---
name: propose
description: >
  Use when the user describes something to build or change and wants it specced before
  implementation — a proposal, design, specs and tasks for a new change. Triggers on propose,
  write a spec, spec this out, plan this feature, /propose, 開 spec、寫提案、幫我規劃這個功能、
  先出 design 再做、把需求整理成 spec. NOT for a small edit that wants no spec files, and NOT
  for implementing a change that already has its artifacts.
user-invocable: true
argument-hint: "<what to build | change-name>"
---

Generate a complete set of spec artifacts for a new change — proposal, design, specs, and tasks — all in one step. Follows **SDD (Spec-Driven Development)** with **DDD (Domain-Driven Design)** domain modeling.

Artifacts created:
- `proposal.md` — what & why
- `design.md` — how (technical decisions, **domain model**, **API contract**, **shared types**)
- `specs/<capability>/spec.md` — acceptance criteria (WHEN/THEN)
- `tasks.md` — implementation checklist grouped by agent type (**TDD-style**: test first → implement → refactor)

After all artifacts are created, **automatically runs validation** (Step 8, Auto-validate and fix) and fixes any issues until no ERROR remains.

**Input**: The argument is a description of what the user wants to build, OR a kebab-case change name.

**Steps**

0. **Detect repo topology (first)**

   Load `${CLAUDE_PLUGIN_ROOT}/references/repo-topology.md` and run its Step 0 detection. Announce the mode.
   - **single-repo** — scan and plan against the one repo (the steps below, unchanged).
   - **multi-repo** — the change may span several child repos. The Step 5 codebase scan covers every repo the change plausibly touches; per-repo grounding is read per touched repo (Step 4); tasks are grouped so each group lands in exactly one repo (Step 7/design), ordered contract-first across repos. `feature-spec/` (the change artifacts) lives at the umbrella cwd, which is never a git repo, so Step 10, Commit spec artifacts, commits nothing.
   - **no-git** — cwd is not a repo and has no child repos. Everything below runs unchanged except Step 10, Commit spec artifacts: there is nothing to commit to, so the artifacts stay un-committed on disk.

1. **If no clear input provided, ask what they want to build**

   Use the **AskUserQuestion tool** (open-ended, no preset options) to ask:
   > "What change do you want to work on? Describe what you want to build or fix."

   From their description, derive a kebab-case name (e.g., "add user authentication" → `add-user-auth`).

   Do not proceed without a clear description of what the user wants to build.

2. **Ensure the feature-spec directory exists**

   Create `feature-spec/changes/` at cwd if missing. Do **not** auto-run `/setup` or generate `config.yaml` — config is optional. If it already exists it is read in Step 4; if not, Step 5's codebase scan is the grounding.

3. **Create the change directory**

   ```
   feature-spec/changes/<name>/
   ```

   If a change with that name already exists, use **AskUserQuestion** to ask if user wants to continue it or create a new one with a different name.
   - **Continue** keeps every artifact already in the directory: Steps 4–6 run against them, and Step 7 generates only the artifacts that are missing. A `tasks.md` with any `<!-- apply-` marker line or any `- [x]` means `/apply` has started on it (the `apply-base` marker is written before the first dispatch, long before any box is checked) — regenerate nothing; stop and point at `/apply <name>`.

4. **Read existing context (grounding)**

   Follow `${CLAUDE_PLUGIN_ROOT}/references/grounding.md` — the canonical grounding step. In short: consult any project-knowledge skill for the working repo(s) first, then `config.yaml` and the agent-facing docs, then plan to front-load external facts (done concretely in Step 7c before dispatching the architect). The rest of this step is the project-context specifics.

   - **single-repo**: read `feature-spec/config.yaml` — the grounding source. Use its `architecture` block (pattern, layers, entry_points) to ground the Step 5 codebase scan (start from the paths it points at), and treat `hard_rules` as non-negotiable constraints for the Step 6 boundary definition and design.md. If it is missing, skip silently and work from the codebase scan alone.
   - **multi-repo**: for **each child repo the change touches**, read `<repo>/feature-spec/config.yaml` if it exists (its `architecture` + `hard_rules` ground work in that repo); if a repo has none, scan that repo's code. Per the topology rules, never generate config here.
   - Find the project's agent-facing docs per `grounding.md` → *The three grounding sources*, item 2, and read the ones governing the areas the change touches.
   - **Staleness check (cheap, non-blocking)**: for each config read, test that the `architecture.layers` and `entry_points` paths still resolve on disk. If one or more do not, warn once — `⚠ config.yaml references N paths that no longer exist (<list>); it may be stale — consider re-running /setup or editing it` — then proceed using what still resolves. Never auto-edit config or block on this.
   - These inform artifact generation but are NOT copied into artifact files

5. **Codebase scan — identify every affected file**

   **Read `${CLAUDE_PLUGIN_ROOT}/references/grounding.md` → *Enumerating what is in the repo* now, and sweep by it.** It holds the rules that decide whether this inventory is actually complete — hand on the grep instead of a count, take every hit one hop outward before calling it the last, sweep declaratively wired code (attributes, filters, middleware, model binding) separately because a call-chain walk cannot reach it, and check git history for files that change together without referencing each other. They apply to every stack; the stack-specific procedures further down this step apply only when their own trigger fires.

   Scan the actual project codebase before clarifying requirements:
   - User specified scope → scan every file within it. No scope → scope it yourself from what the change reaches (the files it names, plus what they pull in through imports, references, and shared mechanisms) and say in the proposal what was scanned and what was left out, per `agent-guidelines` → *Scanning Coverage*.
   - Use `Glob` to list ALL files, then read/inspect each that could be affected.
   - Do NOT rely on filename guessing alone — open files to confirm relevance.
   - Build an **affected-files inventory**: every file to create/modify/delete, with WHY (imports, routes, types, indirect dependencies).
   - Include this inventory as "Affected Files" section in `design.md`. Every affected file must map to at least one task.
   - **Find the precedent for every NEW thing, per operation.** For each new artifact the change introduces (endpoint, service, component, store, migration, etc.), do NOT settle for one feature-sibling. Decompose it into the technical operations it performs (DB access, DI/wiring, class/type shape, layering & file placement, error handling, logging) and record a **Reference implementation per operation** — the existing code that already does *that operation*, even if it lives in an unrelated feature. You have the full codebase in view right now; this is the cheapest place to find it. A change that restructures architecture usually has no same-job sibling, but the repo still performs each underlying operation somewhere — point to those. Only write "no precedent" for a specific operation that genuinely has none anywhere; never collapse the whole artifact to "no analog".
   - **Resolve out-of-repo symbol semantics the design will hinge on.** The repo routinely *names* code whose behavior lives elsewhere — a stored procedure called by string name, an SDK method, another repo's endpoint. When a decision depends on **what that code actually does** (filter/join semantics, return shape, which column it reads), the name is not the fact: locate and read the body (the owning DB-project / SDK / service repo — a project-knowledge skill usually names the mapping) and feed the resolved semantics into the Step 7c architect context verbatim. **Never leave the architect to infer them** — an inference reads as settled fact in `design.md`, survives review because it is plausible, and costs a full re-dispatch when it turns out wrong. Two things to check once you have the body, both invisible from the call site: **(a)** the real filter semantics (two list parameters `AND`-ed together is a cartesian product, not a pair list); **(b)** for every field the design matches / compares / groups on, **which source supplies it on each side** — the same logical field arriving from two different sources is a mismatch no type check catches, and is exactly how a bulk operation writes the wrong value to the wrong record.

   **Dry-run for config-flip and type-level changes.** When a change enables/disables rules, flags, or config that will surface new errors (enabling ESLint rules, turning on `strict`, a feature toggle that changes validation), or changes type signatures downstream consumers depend on (removing index signatures, `any` → `unknown`, narrowing unions, `Partial<T>`), do not estimate the violation count by grepping — grep misses indirect violations, cascading type errors, and tool-specific edge cases. Apply the change temporarily **in the working tree** (no branches — the user manages those; `git stash` uncommitted work first), run the project's verification **and** lint commands (`verification_commands` + `lint_commands` from `config.yaml`; with no config, the invocation the project's own CI runs; never hardcode tool-specific commands like `npx vue-tsc --noEmit` — type-aware ESLint rules surface errors type-check alone misses), and take that output as the authoritative inventory and counts. Then:
   - Classify errors **in-scope** (files this change modifies) vs **out-of-scope** (downstream files). Out-of-scope errors > 0 is **cascade impact**: either expand scope with tasks for them, or reduce the change's aggressiveness to stay backward compatible (keep the `any` default, keep the index signature) and defer the stricter version to a later change. The current change compiles cleanly on its own — never leave out-of-scope errors "for a future change".
   - Create **bounded tasks** from the exact error list — one per error category or file group ("Add optional chaining for 5 nullable properties in stores/main.ts"), never "fix all type errors".
   - Revert (`git restore .`, then `git stash pop` if you stashed). The dry run leaves nothing committed and no branch, so an interrupted one is fully revertible with the same commands.

   **Pattern-removal changes** (e.g., "remove all `: any`", "remove all `@ts-nocheck`", "replace all `var` with `const`/`let`"): The target pattern is valid code that won't produce compiler/linter errors, so the dry-run above won't catch them. Instead:
   1. Grep the ENTIRE scope for the target pattern — this output IS the authoritative inventory. **Pick the pattern off the construct, not off one site's formatting**: the string that matched in the file you happened to read first encodes that file's whitespace and line breaks, so the same construct laid out differently is missed silently. Where the target sits inside a recognizable structure — a class or attribute, a selector, a type, a wrapping element — grep the structural marker first and derive the per-site patterns from what it returns. That is also the only sweep that finds a **second copy of the same mechanism in another module or repo**, which a string lifted from the first copy will not.
   2. **Classify every match before it counts as a member — matching the pattern makes it a candidate, nothing more.** Identify the construct each hit actually sits in, and record the ones that turn out to be something else as excluded, with the reason. A match in a file no task group covers gets the same treatment: add it, or mark it out-of-scope with justification. Skipping this is how the inventory acquires a member that must not change, and the damage is not the miss — it is that the count derived from it becomes the acceptance criterion in `tasks.md`, so the run verifies against a number that already encodes the error and reports complete. Measured: a label rename swept `>Indonesia<` across six baked-HTML classes; five hits were `<option value=ID>` in a resident-country dropdown where `ID` is the ISO 3166 country code, not a language code, and the change shipped a country list reading "Bahasa Indonesia" between India and Ireland while "13 of 13 changed, zero residue" verified green.
   3. Every **member** must map to at least one task in `tasks.md`
   4. Cross-verify against `design.md`: members must equal the sum of the per-file counts in Affected Files, and members plus excluded must equal the raw grep total. Record the excluded ones in the `**Non-Goals:**` list under `## Goals / Non-Goals`, with their reason, **never in Affected Files** — a file that appears there must map to a task (see the top of this step), and an excluded match's file is precisely one no task may touch

   **When tightening types by removing index signatures or widening/narrowing types**, check BOTH directions to discover all fields that must be in the interface:
   - **Backend source** → fields the API actually returns
   - **Frontend usage** → `grep 'variable.'` across all files to find every property access (includes runtime-injected fields not in backend source)
   Take the **union** of both sets. Mark backend-only fields as required, frontend-only fields as optional (`?`) with a comment explaining the source.

   **Representation-change egress trace (when a value's format changes).** When the change alters the *representation* of any value — enum rename, string/format change, type change, unit change, serialization shape — that value almost always leaves the module. Trace every **egress site** where it crosses a boundary you do not fully control: outbound API request bodies / query params / route params / headers, cookies, persisted storage, URL and asset paths, and third-party / CDN calls. Grep the value/symbol across the codebase and follow it to the wire — do NOT assume "internal rename, no external effect". For EACH egress site record: does the external contract change in lockstep, or must the value be **converted back at the boundary** (anti-corruption layer)? A change that renames an internal enum/format but keeps the old wire format at the backend is the single most common false-"no API impact": the correct fix is a boundary converter at each egress, NOT propagating the new format outward. Record the egress inventory and each conversion point in `design.md` (Affected Files + `## External Boundary Contracts`) and in `proposal.md` Impact. **"API: 無/none" or "Backend: 無/none" in Impact is writable only after this trace shows zero egress.**

6. **Clarify requirements and define feature boundaries**

   **First — verify the user's stated flow against the codebase. Treat their description as a hypothesis, not a specification.**

   When the user describes the change as a flow ("A calls B, B writes to C", "the login page hits the auth service then redirects"), that description is how they *remember* the system, and memory goes stale: an endpoint was renamed, a service no longer exposes that method, the call already routes through a gateway. Designing on top of a flow that does not exist produces a design.md that cannot be implemented.

   Take the stated flow apart into its individual hops and confirm each one against the code you scanned in Step 5 (in multi-repo mode, across every repo the flow crosses):
   - The **caller** exists and really calls what the user says it calls.
   - The **callee** exists and exposes that operation, with a matching signature / route / message shape.
   - No **hop is missing** from their description (a middleware, gateway, queue, or adapter sitting between two hops they described as adjacent).

   A hop that does not check out is **not yours to silently correct.** Do not quietly substitute the name you found, and do not design around it — the user may be describing an intent the code has not caught up with, which is a completely different change from the one you would infer. Emit a `NEEDS:` per `skills/agent-guidelines/SKILL.md` → *Signaling Unknowns* and resolve it with the user before continuing, showing what they said versus what the code has. That message reaches the user before the 6e one, so it opens with the 6e summary sentence and `前因／後果／要做` block too.

   Confirmed hops become the backbone of the 6e chain message. Once the flow holds up, continue:

   **a. Identify ambiguities and surface assumptions** — vague scope, undefined behavior, missing edge cases. **Enumerate every implicit assumption you are making** as you interpret the request (e.g., "assuming admin role is required", "assuming pagination reuses the existing pattern", "assuming no backfill is needed for existing data"). Hidden assumptions in your reasoning become silent bugs in design.md — externalize them so the user can correct them.

   **A reference artifact the user hands over is the spec for everything it shows.** When the request comes with something the output must resemble — a sample report or PDF, a screenshot, a mockup, an export from the tool being replaced — every column, label, calculation and layout choice it shows is the default, and the recommendation you attach to a question about it is the sample's version. Recommend a divergence only where the sample's version cannot work in this system — data it relies on does not exist here, or a case this system has that the sample cannot express — and name which; a divergence that is merely tidier is not one. Observed: a statement spec recommended three departures from the customer's sample PDF on tidiness grounds (Prepaid as money received instead of amount asked, so no short-payment rows; its own label for a top-up row; that label moved to another column), the user accepted each recommendation, and after seeing the output restored the sample's version of all three, each costing a spec, code and test round.

   **b. Define boundaries (multi-dimensional)** — draw scope on five axes, not just features:
   - **Feature**: in-scope capabilities vs out-of-scope (separate changes)
   - **Integration (boundary contracts — bidirectional)**: identify every boundary this change touches and, for each, list **both sides + all consumers**, then decide per boundary: change in lockstep / add a conversion layer / version with a compatibility transition. Do this before designing — the boundary is drawn first, then both sides are designed across it. Two directions, same discipline:
     - **You own the boundary and change its contract** (an API you expose, an event/message schema, a shared type, a DB column): enumerate **every consumer** and verify each still works. If a consumer cannot change in lockstep (other repo, external client, in-flight data/messages), you MUST version or keep a backward-compatible transition — never break a consumer silently. The Step 5 codebase scan (single-repo) or per-repo scan (multi-repo) is where you find the consumers; a **semantic** change types don't catch (field meaning, status code, runtime nullability, default value) still needs this — do not lean on the type dry-run alone.
     - **You cross a boundary you do not own** (send a value to a backend/third-party, write a URL/asset path, set a cookie): this is the **representation-change egress trace** from Step 5 — convert at the boundary to the format the other side expects (anti-corruption layer).

     Record the per-boundary decisions in `design.md` `## External Boundary Contracts`.
   - **Data**: tables/collections in scope, migration/backfill expectations. **When a schema / persisted-data shape changes** (new/renamed/dropped column, table, index, or a type/format change to stored data), the design MUST state a **backfill plan** for existing rows and a **rollback plan** — record them in `design.md` `## Data Migration & Rollback`. Also decide **idempotency** for any operation that can be retried or redelivered (client retry, at-least-once queue/webhook) — the reviewers flag non-idempotent mutation paths.
   - **NFR budget**: performance targets, security requirements, UX constraints that apply to THIS change
   - **Reversibility**: how hard is this decision to change later (easy / hard / irreversible) — drives how careful the upfront clarification needs to be. **Safe-by-default rule (irreversible / destructive operations):** when the change performs an action with no undo — bulk deletion, mass external mutation (e.g. patching/removing remote resources), data purges — the *proposed default* MUST be the safe one: dry-run / preview / explicit-confirm, with the destructive behavior as an opt-in the caller consciously requests (e.g. `dryRun` defaults to `true`). This is the design you propose in the Scope Contract from the start — NOT a hardening to be added later by review. Do not let caller convenience ("they'll just call it directly") set a destructive default; identifying the risk is not enough, the default must encode the safe choice.

     **A runtime switch is a question for the user, not a conclusion for `design.md`.** A feature flag, a global setting, a kill switch — each is cheap to write and expensive to own (a key per environment, a flip order, a dashboard to watch between flips, a retirement), none of it work an agent can do or the user asked for. Measured: a change across four deployments proposed three new runtime switches, each with a sound reason, and the user first learned of them in the final handoff — 「我沒說要做 toggle」. So put a proposed switch on the **6e chain message**'s `NFR/Data/Reversibility` line with its cost attached — which switch, in which system, who creates it, and the alternative (usually: ship it on, revert the deploy if it misbehaves) — one line each. A "no" is a legitimate answer the reversibility axis records as their call. Not for a switch the user asked for, nor one the codebase already has and the change merely reads.

   **c. Assess size** — two directions:

   **Measure the production edit surface, not the task count** — the files the change actually writes and roughly how much of them. Task count is not a proxy for size: verification tasks, "do not touch X" constraints and handoff items all inflate it while carrying no edits, so a change can present 18 tasks and produce three commits totalling 13 changed lines. Sized by tasks it clears every gate below; sized by what it writes it fails the second one, which is the answer that was wanted. Count groups and agent types too — those are what `/apply` turns into dispatches.

   - **Too large** — if 3+ independent capabilities, or an edit surface no one could review in one sitting, suggest splitting. Each split should be self-contained and focused on one concern. Example: "Add user management" → `add-user-registration`, `add-user-profile`, `add-user-roles`.
   - **Too small for full spec (downgrade suggestion)** — if the change is a single capability, single layer, with no cross-cutting integration and an edit surface of a few files whose content is largely **declared values** (version pins, image tags, config keys, feature flags) rather than logic, the full `/propose` → `/apply` spec ceremony (4 artifacts, architect dispatch, validation) is likely overkill. Measured: a runtime-version bump that landed as 13 lines across 8 files ran the full pipeline at 10 agent dispatches over 46 minutes, and its whole implementation was one commit. Say so in one line and offer the lighter path: **`/quick <description>`** (inline analysis + review, no spec files), or just a direct edit if the user is at the keyboard. Spec artifacts earn their cost mainly when the work is large, spans sessions/people, or must be handed off — so still proceed with full `/propose` if the user wants that durable record; this is a suggestion, not a gate. Ask once via the Step 6e message (or proceed with full spec if they already signalled they want it).

   **d. Settle the approach** — from the codebase scan and requirement analysis, pick the implementation approach and say why; it becomes the Step 6e message's `做法` line, so the architect never commits to a direction the user didn't intend. Alternatives (#2/#3, one sentence + key trade-off each) appear only when there is a real trade-off the user must arbitrate; with one viable approach, say why the others were ruled out.

   **e. Ask the user** in a **regular chat message** ending on its `問題` line, then wait for the reply; a message with no `問題` waits for nothing and carries straight on to 6e2. Not AskUserQuestion: the dialog can hide the text around it, and the opening block below carries timelines and before/after drawings a dialog does not hold. Goal: surface only what the user needs to decide on; hide what's already obvious.

   ```
   <one sentence that says the whole change>

   前因：<why this change exists — who hit what problem, which decision or event started it>
   後果：<what stays broken if nothing is done, or whose behaviour changes once it ships>
   要做：<the change itself, as the flow before and after>

   理解的鏈：
     <Layer/Module A> → <Layer/Module B> → <Layer/Module C> → ...
     （e.g. User input → AuthService.login → JWT issuer → /api/auth/login → useAuth composable）

   影響：<Backend(新/改)> · <Frontend(新/改)> · <DB(table)> · <其他>
   規模與執行環境：<資料量級(每單位輸入撈出的母體上界) · timeout/gateway 等硬限制(可否調整) · 取代的既有流程>

   預設（不對就講哪一條）：
     - <assumption 1>
     - <assumption 2>
     - <assumption 3>
   未定（影響面）：
     - <unknown 1> — 若 X→Y，則 design 的 Z 會變
   NFR/Data/Reversibility： <one line; "無" 可省略>

   做法：<recommended one-liner — 只列推薦那條；替代方案只在真有 trade-off 時才列 #2 #3>

   問題：<只列必須使用者回答的；無→空>
   ```

   **Format guardrails for the chain message**:
   - **The one-sentence summary and `前因／後果／要做` open the message, before any question or chain**, so the user reads what the work is and why before being asked anything about it. Draw them from the material the user handed over — a pasted ticket or item, read whole with its description, comments and parent or linked items — and from the Step 5 scan; a cause that material does not state is written as not stated (「單上沒寫為什麼」), never inferred, and a cause worth asking about goes in `問題`. Each runs as long as it needs, in the form its content has: a cause made of several dated events is a timeline, a change to a flow is that flow drawn before and after with one worked example's numbers.
   - After that opening block, the chain is the centerpiece — express the change as a flow of named symbols/modules so the user reads it like a diff (`A → B → C`), not a tree of bullets.
   - **Hide noise**: in-scope/out-of-scope only when split is suggested or scope is non-obvious. Otherwise the chain itself implies scope.
   - **Three defaults max**, one line each. Defaults are interpretations the user might disagree with; do NOT list trivially-true facts ("使用 TypeScript") — those are not assumptions, they're context.
   - **`規模與執行環境` is required whenever the change iterates an unbounded population or performs bulk external mutation** (batch API writes, mass updates, migrations, backfills); omit it for genuinely bounded work. It asks for three environment facts only the user has, and asks them now: **expected volume**, **hard runtime limits** (gateway/proxy timeout, request size, rate limit — and whether each is adjustable), and **which existing process this replaces**. Volume decides whether a synchronous request can complete at all, a fixed timeout decides whether the HTTP response is a usable output channel, and the legacy process is the de-facto spec; learning them after `design.md` exists means re-running the architect and re-deciding the execution model. Distinct from `NFR/Data/Reversibility`, which states **your** conclusion.
   - **Volume is the number the machine actually holds, with a ceiling.** When each unit of input fans out into a queried population (one file row → a query returning N members), ask for the **derived count per unit of input**, not the submitted count. 「十萬以上」 is a floor, and a design whose peak memory is O(population) cannot be judged against a floor — press for the number the design must survive, count the real population with a lookup tool where one exists, and if it stays unknown put it in `未定` with the consequence spelled out and pass it to the architect labelled as an estimate.
   - **Ask with the consequence attached, never a bare menu of numbers.** 「同步請求 + 一次撈進記憶體，十萬還撐得住，百萬會 OOM／逾時；超過那條線我就改成分頁串流或非同步 job」 turns a number the user does not have into a decision they can make. Where you offer bands, each band carries its consequence; the consequence rides on the question and buys the chain message no extra lines.
   - **A scale answer must change something** — the execution model it selected, the mitigation it forced, or a risk recorded as knowingly accepted at the size that triggers it. Recording the number and building what you were already going to build is the failure this line exists to prevent.
   - **When the change replaces an existing manual/legacy procedure (a script, a hand-run query, a runbook), read it and diff its semantics against the request clause by clause**, then put every divergence in `未定` for the user to confirm. Do not assume the new behavior matches the old just because it replaces it — an `AND` in the old query where the request implies two *independent* conditions is a different feature, and that gap never surfaces from the ticket text alone.
   - **Questions section is the ONLY place open clarifications go** — keep it short. If empty, omit the line.
   - If the input is detailed and the chain + defaults already cover everything, the message after the `前因／後果／要做` block can be ~10 lines total — ~12 when `規模與執行環境` applies. Long chain messages are a smell — the user can't read them.

   **Map first, when the change takes a stance per category.** A change that treats several kinds of record or component differently (a cascade on cancel, a migration across entity types, a permission change across modules) runs 6e in two rounds, because a detail question asked on an unconfirmed map gets answered on a wrong one. Observed: an order-cancellation chain message asked a schema-level question about one category while the category map under it was unconfirmed and wrong; the user had to ask twice to learn which blocked categories had no manual way out, then asked for the two halves to be separated.
   - **Round 1, the map.** The opening block, a drawing of how the categories hang together and of the flow before and after, and one table: each category, the states inside it that change the stance, the stance per state (handle automatically / block / leave), and for every block whether the user can clear it by hand today. Categories split on one axis, the kind of record or component; a state such as "paid" or "awaiting release" is a row inside its category, never a category of its own. No schema, column, view or other implementation detail. Its `問題` holds only questions whose answer changes the map, and a block nobody can clear by hand is one of them, never a default. It always waits for the reply: with no such question, its `問題` asks the user to confirm the map.
   - **Round 2, the details.** From the confirmed map, write the chain message above, starting at the chain, since round 1 already carried the opening block. A question the map already answered is dropped; what remains goes through 6e2.
   - A change with one category, or one stance for all of them, has no map to confirm: 6e runs once, as above.

   **e2. Converge every unresolved fork before the Scope Contract**

   The chain message is a **snapshot** — it asks what you knew to ask when you wrote it, and answers open doors: the user picks approach #2 and three questions about #2 now exist; a corrected default cascades into a decision nobody has made. Step 6g allows one correction round precisely because this loop is where those get resolved.

   **The gate is consequence, not timing.** Enter this loop whenever **any** unresolved item could change `design.md` — from the 未定 list, opened by an answer, or a consequence of a correction — without distinguishing pre-existing from newly opened. An unresolved fork carried into 6g becomes a guess baked into `design.md`. **Skip this step only when nothing left open can change the design** — then go straight to 6g.

   When you enter it:
   - **One question at a time**, and wait. A batch of questions is the snapshot problem again in miniature — the user cannot see which answers depend on each other, and question 3 is often void once question 1 is answered. So the question whose answer changes which other questions exist goes first.
   - **Every question carries your recommended answer**, with a one-line reason. The user should be able to reply `2` or `不對，是 X` and move on; make them compose a paragraph and they will start rubber-stamping.
   - **Look facts up; ask only for decisions.** If the answer is discoverable in the repo, the config, or a tool you have, go get it. The user's time is for judgment calls only — and a fact you looked up beats an answer they half-remember.
   - **Exit on consequence, not on count.** Stop when nothing still open can change `design.md` — not when the questions feel like enough. There is **no question budget**: correctness outranks the round-trips, so a fork that matters gets asked no matter how many came before it. If you find yourself well past a handful of genuine forks, that is a **signal about the change, not permission to stop asking** — the change is too large to spec in one pass, so say so and return to 6c to split it, carrying the answers you already have.

   Everything resolved here folds into the Scope Contract below. Step 6g's one-correction-round limit is **unchanged** — this loop exists to make that limit hold, not to relax it.

   **f. If splitting — plan the sub-change chain (artifacts are written later in Step 7)**

   Decide the order in which sub-changes will be generated (earlier informs later) and what each sub-change's `proposal.md` will declare in its **Dependencies** section. Do NOT write any artifact files in this step — actual generation happens in Step 7 after the Scope Contract (Step 6g) is confirmed.

   Dependencies section format (to be included in each sub-change's `proposal.md` during Step 7):

   ```
   ## Dependencies
   - **Depends on:** [list of change names this change requires to be applied first, or "none"]
   - **Depended by:** [list of change names that require this change, or "none"]
   - **Execution order:** N of M
   ```

   This makes the dependency chain visible to users and to `/apply-all`. A combined summary with the full dependency graph is shown after Step 7 completes for all sub-changes.

   **g. Confirm scope contract before generating artifacts**

   **Read `${CLAUDE_PLUGIN_ROOT}/skills/scope-contract/SKILL.md` in full before composing the contract.** That skill is the single source for this gate — the contract template, the depth rule (single-hop → one table row; multi-execution-path → expanded 現在/改成 behavior chain), every format rule, and the one-correction-round limit. Do NOT reconstruct it from memory: the depth rule and the format-change tracing rule are exactly what stop this gate from degrading into an unreadable wall the user rubber-stamps.

   After the user answers 6e/6e2 (or immediately, if 6e had no Questions), synthesize everything into the Scope Contract that skill defines and show it back as a **regular chat message — NOT AskUserQuestion**; this is a final sanity check, not an open clarification round. Then wait for the user's reply.

   Three things this step adds on top of that skill:

   - **Split changes**: one combined Scope Contract, each sub-change under its own heading, ordered by the dependency chain from Step 6f.
   - **Length signal → split**: when the contract cannot fit under ~25 content lines (counted as the scope-contract skill counts them) even after collapsing single-hop items to table rows, return to 6c/6f and split into sub-changes rather than shipping an oversized contract.
   - **On confirmation (or one correction), proceed directly to Step 7** — do NOT loop on this checkpoint. More than one correction round means Step 6e was under-specified; treat it as self-feedback for future runs.

   **Purpose**: catches interpretation mismatches BEFORE the architect agent writes design.md. A wrong design.md costs 5–10 minutes to regenerate; a wrong Scope Contract costs 10 seconds to correct here.

7. **Generate artifacts in dependency order**

   Generate each artifact following the templates in `${CLAUDE_SKILL_DIR}/templates/`. The dependency order is:

   ```
   proposal (standalone)
       ↓
   specs (depends on proposal — defines acceptance criteria FIRST)
       ↓
   design (depends on proposal + specs — specs are constraints the architect must satisfy)
       ↓
   tasks (depends on: proposal, design, specs)
   ```

   For each artifact:
   - Read the corresponding template from `${CLAUDE_SKILL_DIR}/templates/` for structure guidance
   - Apply project context from `config.yaml` as constraints (do NOT copy into the file)

   **a. proposal.md**
   - Fill in Why (motivation, min 50 chars), What Changes, Capabilities (new/modified), Impact
   - Capabilities must use kebab-case names (these become `specs/<name>/` directories)
   - Impact should clearly indicate which layers are affected (Backend, Frontend, API, Database, etc.)
   - A capability the change cannot wire yet (the upstream has no endpoint) is recorded under What Changes as left untouched or removed, never as kept commented out — `skills/agent-guidelines/SKILL.md` → *Comments: default to none*

   **b. specs/<capability>/spec.md** (FIRST — defines acceptance criteria before design)
   - Read proposal.md
   - For EACH capability listed in proposal's "New Capabilities" and "Modified Capabilities":
     - Create `feature-spec/changes/<name>/specs/<capability-name>/spec.md`
   - Each requirement uses `SHALL` or `MUST`
   - Each requirement has at least 2 scenarios with WHEN/THEN (happy path + edge case minimum)
   - Scenarios should also cover: error cases, authorization (if applicable)
   - Spec THEN clauses define the **acceptance criteria** — these become constraints for the architect
   - **Grounding requirements for THEN clauses** (prevents the four common hallucination patterns):
     1. **Tool-behavior assertions** ("pnpm does X", "vitest emits Y", "npm includes Z by default") MUST be verifiable via a concrete command (`pnpm … --dry-run`, `npm pack --dry-run`, `node -e …`). Prefer "the THEN output is whatever `<command>` produces at the current HEAD" over asserting a specific string from memory. When uncertain about a tool's semantics, run the command against the current repo during propose and quote the actual output.
     2. **Historical / temporal references** ("retained from the previous fix", "preserved from v1.1.0", "as introduced in commit X") MUST cite a specific SHA plus the exact line the claim refers to, or be removed. Phrases like "前次修復保留" / "previously fixed" without a SHA are hallucination bait — the model fabricates plausible-sounding history that never happened.
     3. **Exact-string invariants** (`files: ["dist"]`, `types: ["vitest/globals"]`) MUST be rewritten as **necessary-condition invariants** (`files MUST at least include "dist"`, `types MUST include "vitest/globals" and "node"`) unless the exact-match is genuinely load-bearing. Ecosystem conventions (Changesets adding `CHANGELOG.md`, tool defaults injecting metadata) will routinely extend these arrays in valid ways; over-tight specs force agents to fight the ecosystem.
     4. **Domain values used in examples** — an enum member, a status, a tier or role name, a config key — MUST be read from the declaration, even when the value is only illustrating a scenario. Naming a real type and inventing one of its members is what slips through: the type resolves, so the clause looks grounded. And an example value does not stay in the spec — every downstream task prompt quotes it, implementers put it in test data, and it reaches user-facing documentation as an instruction. One invented value therefore costs every consumer a separate discovery and correction. Grep the declaration and use a real value; where a placeholder genuinely reads better, make it obviously not a value (`<currency>`, `<tier>`) rather than a plausible-looking invention.

   **c. design.md** (AFTER specs — architect receives specs as constraints)

   On Codex read `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` → *Codex routing* before any designer or architect dispatch. Use it for every role load and follow-up below.

   **Front-load external facts first (orchestrator)** — `${CLAUDE_PLUGIN_ROOT}/references/grounding.md` → *The three grounding sources*, item 3, before dispatching: resolved values go into the architect's context below and into `design.md` with how/when each was obtained; what stays unresolved the architect raises as a `NEEDS:` (handled in step d).

   **Design it twice (conditional — run BEFORE dispatching the architect).** Your first idea for an interface is rarely your best one, and an architect working alone in one context tends to elaborate its first shape rather than genuinely compete alternatives against it. When this change **defines a new interface others will depend on** — a new API contract, a new shared type or module boundary, a new seam between layers or repos — spend one parallel round generating rival shapes first, then let the architect judge them.

   **Skip it** when the shape is already determined: the change mirrors a Reference implementation found in Step 5, it is precedented CRUD, it is a refactor whose target shape is fixed, or it only touches interfaces that already exist. Running it there is ceremony — the same gold-plating `agents/architect.md` → *Decision Records* warns about for routine decisions.

   **When it applies, read `${CLAUDE_PLUGIN_ROOT}/skills/codebase-design/design-it-twice.md` in full before dispatching anything.** That file is the single source for the method — how to frame the problem space, the exact set of opposed constraints to hand each designer (and the fourth one that applies only across a network or third-party boundary), the dispatch rules including **the no-write instruction that is the only thing keeping these designers read-only**, and the output contract each designer returns. Do NOT reconstruct any of it from memory or from this step: a constraint set half-remembered produces designers that quietly agree with each other, which is the exact failure the fan-out exists to prevent.

   One thing this step adds on top of that file: dispatch the designers with `subagent_type: "sdd:architect"`.

   Then feed **every proposal verbatim** into the architect's prompt below, and instruct it to judge them as that file describes — compare on **depth, locality, and seam placement**, commit to one, hybridize where a rival's element is genuinely better, and record the chosen shape plus the rejected ones and why in `design.md` `## Decisions`. The architect decides; the fan-out only widens what it gets to decide between.

   Dispatch the **architect agent** with the **Agent** tool (every Agent-tool subagent runs in the background):
   - `subagent_type`: `"sdd:architect"`
   - **Trade-off depth scales with stakes** — `agents/architect.md` → *Decision Records* holds the high-stakes / routine split, and the dispatch loads it. Tell the architect to reuse the Step 6b Reversibility classification there.
   - **Feed pre-collected context**: The prompt includes the **complete affected-files inventory from Step 5** (including the **Reference implementation pointers** found there), the proposal.md content, **all completed spec files from Step 7b**, the **full contents of the `config.yaml`(s) read in Step 4** — single-repo `feature-spec/config.yaml`, multi-repo one per touched child repo, each labelled with its repo (there is no umbrella config) — (the `architecture` block and `hard_rules` are constraints the design MUST honor — surface `hard_rules` to the architect as non-negotiable), and the design.md template from `${CLAUDE_SKILL_DIR}/templates/design.md`. Include any file contents you already read during the codebase scan (store definitions, key interfaces, usage patterns, etc.). Forward the agent-facing doc paths found in Step 4, each with what it governs, not their contents. If `config.yaml` does not exist, omit that section entirely — do not fabricate placeholder content.
   - **Record patterns to mirror, per operation**: do not restate the rule here — it is `agents/architect.md` → *Design Principles*, which the dispatch loads. Instruct only the two things that file cannot know: the **Reference implementations** come from the Step 5 affected-files inventory forwarded below, and each operation's anchor must be named in `design.md`.
   - **Implementation strategy**: the prompt instructs the architect to decide and record the implementation strategy — **Contract-First (the default)** or **Walking Skeleton** — in `design.md` `## Decisions`, with its reason. Do NOT restate the selection criteria here: they live in its own `agents/architect.md` → *Implementation Strategy Selection*, which the dispatch loads. Instruct only the two things it cannot get from there: **Contract-First is the default, so a departure needs an explicit reason**, and if it picks Walking Skeleton the decision record MUST carry the three required specifics that section lists.
   - **Spec THEN clauses bind the design, and a missing external fact is a `NEEDS:`** — both are `agents/architect.md` rules (`CONFLICT:` for a clause it disagrees with); forward the specs and do not restate them.
   - **The Step 5 inventory is the architect's starting point, not its boundary.** Say so: "The affected-files inventory and file contents below come from a full scan — start from them rather than redoing that scan; verify or extend them where a design decision depends on it." A full re-scan wastes the context already paid for; a ban on reading anything leaves the architect designing on an inventory it cannot check.
   - Instruct the architect to write `design.md` directly to `feature-spec/changes/<name>/design.md`, and, if that write fails, to reply with the full `design.md` content inline instead. The Claude Agent tool takes no permission mode — the architect inherits the session's, so in a session that prompts for writes a background write can fail. On an inline reply, save it verbatim to that path: copying the architect's text is not writing the design.

   **d. Resolve conflicts and cross-validate**

   **Wait for the architect to complete; do not write design.md yourself.** The split is by role, not capability: the orchestrator holds the scan and the specs, the architect holds the design — a design written by the party that also wrote the acceptance criteria has nobody left to raise a `CONFLICT:` against them, and `agents/architect.md` carries the design checklists this skill deliberately does not repeat. If the agent is taking long, check its progress rather than overriding it.

   Once the architect agent completes, read the generated `design.md`:

   **d0. Resolve NEEDS markers (resume the architect)**: If the architect emitted any `NEEDS:` lines (or wrote `NEEDS` markers into design.md), it is paused on an external fact, not finished. Resolve each using whatever tools the environment provides (connected MCP servers, lookup tools, project-knowledge skills, or the user), then **resume the SAME architect with `SendMessage`** — its context is intact, so do NOT re-dispatch a fresh architect. Wait for it to finish design.md with the facts incorporated. If a resolved fact invalidates a spec assumption, note it for d2. Only proceed once no NEEDS remain. (If a NEEDS is genuinely unresolvable, surface it to the user before continuing.)

   **d1. Resolve CONFLICT markers**: If the architect marked any `CONFLICT:` items:
   - Collect ALL conflicts into one structured **AskUserQuestion** message:
     ```
     Spec 與 Design 有以下衝突：
     1. Spec says [THEN clause]. Architect recommends [alternative] because [reason].
     2. ...
     For each: keep spec / adopt architect's approach?
     ```
   - Based on user's decision, update the losing side (spec OR design) to align
   - If no CONFLICT markers, skip this step

   **d2. Cross-validate** (even if no conflicts):
   - Do spec scenarios reference types, endpoints, or domain concepts that match `design.md`?
   - If the architect found additional affected files not in your Step 5 inventory, update your understanding accordingly — these must be reflected in tasks.md.
   - This step is quick — only check names, paths, and types, not rewrite specs.
   - **Both artifacts must agree** — if any remaining inconsistency is found, fix whichever side is less specific (usually update spec names/paths to match design's concrete choices).

   **e. tasks.md** (follows **TDD** — Red/Green/Refactor cycle)
   - Read proposal.md, **the architect-generated design.md**, and all specs first
   - Use design.md as the authoritative source for affected files, decisions, and migration patterns — do NOT contradict it

   **Grouping principle: each group = one reviewable unit = one final commit.** The orchestrator squashes each group into a single commit after implementation, so a reviewer must be able to understand each commit in isolation. Four invariants every group satisfies:

   1. **One agent type and one app per group** — a mixed group produces a mixed-concern commit. The whole group goes to one pack, so its tasks also share one app (one language and framework): a C# API and a Nuxt `server/api/` route are both `(Backend)` and still two groups.
   2. **One child repo per group (multi-repo)** — annotate the owning repo on the heading, `## 1. … <!-- repo: services/search-api -->`; a change spanning repos is one group per repo, wired contract-first (the repo defining a shared API/type/schema runs first).
   3. **The heading names the concern, not the agent type** — `## 1. Search API and service layer`, never `## 1. Backend tasks`.
   4. **`<!-- depends: N[, M...] -->` on the heading wherever a group consumes another's output** — the orchestrator topologically sorts these into a linear order (writes are single-threaded, contract-defining groups first; in multi-repo, groups in different repos may run in parallel).

   - **Grouping follows the implementation strategy design.md chose (Step 7c) — read it, do not re-decide it here.**
     - **Contract-First (default)** → group by layer / concern: the contract-defining layer first, then its consumers; shared types several groups need get their own group with dependencies.
     - **Walking Skeleton** → group **1** is the end-to-end skeleton (`## 1. 端到端骨架（hardcode 打通）`), covering the exact path design.md named, with placeholders in every layer; groups **2..N** are the per-layer harden groups, each annotated `<!-- depends: 1 -->` (plus any harden-to-harden dependency), in the harden order design.md gave. The tasks reflect: every placeholder carries a `SKELETON:` marker comment (e.g. `// SKELETON: replace in harden phase`); the skeleton group has no unit-test tasks — it is an integration probe (`test-driven-development` → *Walking Skeleton*) and still contains a task proving the end-to-end path runs; **every placeholder site named in the skeleton group is covered by a harden task** that replaces it (an uncovered site is an error `/validate` rejects); group 1 obeys the four invariants above.
   - **Refactoring / migration / style changes group by type of change, not by directory** — one kind of mechanical operation across all affected files is one group (a reviewer would call it "the same change, different files"); the same operation split per directory produces redundant commits.
   - **A structural move bundles its dependent config updates into the same task** — `git mv`, directory restructuring, or path renames together with every config that references the old paths (tsconfig `include` / `paths`, ESLint `parserOptions.project`, Vite `lib.entry`, Vitest `setupFiles`, package.json `main` / `exports` / `files`, CI path references). Split per file, the post-move / pre-config state is inconsistent: pre-commit lint and `tsc` cannot pass, and agents end up committing with `--no-verify`. A move genuinely too large for one commit (> ~40 files) splits by **independent move units** (library source as one, docs as another), never by operation type within one unit.
   - **Each group names its Reference implementations, per operation.** Carry the per-operation precedent pointers from Step 5 into a `Reference:` line under the heading (e.g. `Reference: DB access → src/Api/Orders/OrderRepository.cs (SP-based); DI → src/Api/Startup.cs; error handling → Result pattern in OrderService.cs`). The implementing agent opens these first and mirrors each operation's approach. Mark an operation `none` only when it has no precedent anywhere — never a bare `Reference: none` for the whole group because no same-job sibling exists.
   - **Tag each task with an agent type** in parentheses — a pack tag such as `(Backend)`, `(Frontend)`, or a core tag such as `(E2E)`. Read `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` → *Core roles* and *Stack packs* now: they are the only rule for valid tags — the core tags, the *Known tags*, and any tag an installed pack declares — and the tag only, never a pack: which installed pack takes it is picked at dispatch. A `(Performance)` or `(Security)` task is a read-only review of a named surface; the fix it recommends is a separate task tagged by the stack that owns the code.
   - The orchestrator dispatches **one agent per group**, sequentially in dependency order on the current branch (single-writer); each group's agent reads the prior groups' committed code. You decide group granularity — do not ask the user to choose a commit strategy.
   - **Group size, both directions.** Every task has a finite scope fixed by the Step 5 inventory / dry-run — never an unbounded group. A group with analytical tasks (judgment calls, cascading errors) and > 6 tasks splits by concern; mechanical groups (find-and-replace, annotations, imports) can be larger. And a group is not free: each one costs `/apply` a full dispatch that re-reads `design.md` and its specs before writing a line, so adjacent groups sharing an agent type, with no dependency between them and individually small, merge when one honest commit message still covers the result. Genuinely separate concerns stay separate — that dispatch is the price of a clean commit.
   - Implementation tasks follow the `test-driven-development` cycle (test first, then implementation, then refactor); the group lists the work, not each phase as its own task.
   - **E2E tasks**: each spec WHEN/THEN scenario becomes an E2E acceptance test case — Playwright for a web app, a scene-runner test for a Godot game (`qa-engineer` picks by the repo).
   - Each task starts with a verb, is actionable, and is scoped to one logical unit, numbered under its group: `## 1. Search API and service layer` → `- [ ] 1.1 (Backend) Add SearchService with keyword filtering, test first`.
   - Every spec scenario is traceable to at least one task.
   - **No `Test` groups** — unit tests belong inside implementation tasks; E2E tests are tagged `(E2E)` in their own group.

   **A task is work a dispatched agent performs. Everything else goes in `## 交付後由你執行`, at the end of the file, outside the numbered groups.**

   The split is by **who acts**, not by how technical the work is: whatever completion depends on the user — triggering an environment deployment, approving a release, entering a credential only they hold, clicking through a third-party console, observing a dashboard that exists only in production, **judging whether a rendered thing looks right** — is theirs, and no agent can ever tick its box. Written as a numbered task it becomes a checkbox `/apply` can never close: a runtime-upgrade change shipped 18 tasks of which 5 were stg/uat/prod deployments the user triggers by hand, and the run ended at 13/18 with five permanently open boxes, reporting a finished change as incomplete. **The rendered-appearance entry is the one an available environment does not buy back**: "the label fits on one line", "the two columns still align", "nothing is clipped" close on somebody's eye rather than on evidence, so reachability changes nothing about whose they are.

   Entries in that section are `- ` bullets, never `- [ ]`, so nothing counts or reconciles them. Each states the action, the environment or system it happens in, and what to look at to know it worked. Order them the way they must actually be done. `/validate` does not require them to be covered by tasks, and `/complete` does not block on them.

   - **Reaching for that section is the last resort, not the first.** An external system being unreachable from the dev environment does not make the work the user's — it makes the real call unavailable. Where the code path is implementable against a stub (a translation service, a payment gateway, a mail provider, any third-party API with a defined contract), it stays an ordinary task: the agent implements the full path against a mock, tests it, and the handoff section records the single swap the user performs — replace the stub with the real credential/endpoint, and what to check. That keeps the work done and reviewable instead of leaving a hole; a task deferred whole because one call could not be made is a task nobody finishes.
   - **Where a task's own verification is the user's while its implementation is not, the task stays and the verification moves.** Split them rather than moving the pair.
   - **A rollout or deployment sequence is written once, here, as the ordered actions the user takes.** Which environment first, what to watch before advancing, and the operational undo they perform on the spot (repoint the deployment at the previous image tag, disable the flag) are the user's to execute, so they belong in this section rather than as numbered tasks. This does not move the **data** rollback and backfill plan, which stays in `design.md` `## Data Migration & Rollback` per Step 6b — that one is a design decision reviewers check, not a runbook step. `design.md` keeps only the *decision* and its reason — why that environment leads, what the ordering buys — because that is what a reviewer needs; restating the sequence there as well leaves two copies that drift. Measured: one change carried a full cluster-by-cluster rollout plan as design prose **and** as five numbered tasks, and every one of those five stayed unchecked because no agent could ever run them.

   **Every verification task states what it would catch that the cheaper checks already in its group do not — and is dropped when the answer is nothing.** Verification is not free evidence: it is a dispatch, a wait, and a report to read. One that re-establishes what the build, the test suite or a file inspection has already established buys a number the reader already had. An expensive one — a container build, an environment spin-up, anything running under emulation — additionally names why the cheap evidence is insufficient, because its cost is measured in minutes: the same runtime-upgrade change spent an emulated `docker build` on evidence its build and TFM inspection had largely covered. **This trims the ceremony, never the acceptance criteria**: a spec THEN clause always keeps a task that establishes it, and "the build passed" is not a substitute for a scenario about runtime behaviour.

   **What survives that is written as an assertion on the artifact that produces the value, and only what cannot be asserted stays a look.** Most "open it in an environment and confirm" tasks are asking about a value some artifact already determines — baked or templated markup, a generated string, a config the renderer reads, a computed style — and an assertion where that value is produced is local, permanent, and stronger than one person's one-time look. Measured: one change asked for twelve separate uat domain visits to confirm a label that six `GetHtml()` classes emit; one parameterized assertion covers all twelve, in the repo, on every future run. What genuinely emerges only from rendering is then the appearance judgement the who-acts split above hands to the user, so it becomes a handoff bullet rather than a numbered task. **The artifact behind that look is rendered by the runtime that ships**, whether a handoff bullet or a task produces it: the deployed image or the container the project runs it in, never the development host, because server-side rendering depends on what that runtime has installed (fonts, locale, a headless browser build). Name that runtime in the task or bullet. Observed: a generated PDF checked on the dev host, which has Arial, wrapped every date in the deployed Linux image, which has no system fonts and fell back to a wider one; the user found it after the PRs were open.

8. **Auto-validate and fix**

   After all artifacts are created, run two layers of validation:

   **a. Semantic self-review** — before structural validation, check for quality issues:
   - **Placeholder scan:** anything in any artifact that defers content to later or to another place — `TBD` / `TODO`, a vague directive ("add appropriate error handling"), "same as Task N" (agents read tasks independently), a test task with no scenarios, a type / function / endpoint no artifact defines — is replaced with the actual content.
   - **Type/name consistency:** Do types, method signatures, endpoint paths, and component names used in `tasks.md` match what's defined in `design.md`? A function called `searchUsers()` in design but `findUsers()` in tasks is a bug. Cross-check all shared names across artifacts.
   - **Internal consistency:** Do any sections across artifacts contradict each other? Does the design match the proposal's capabilities? Do tasks cover all spec scenarios?
   - **Scope check:** Has scope crept beyond what user approved? Are there tasks not traceable to a spec requirement?
   - **Ambiguity check:** Could any requirement be interpreted two ways? If so, pick one and make it explicit.
   - **Walking-skeleton coverage (only when design.md chose that strategy):** a planned `SKELETON:` placeholder described in the skeleton group is **not** a placeholder-scan violation — it is the strategy. But verify the other half: derive the list of placeholder sites the skeleton group introduces and confirm **each one** is replaced by a specific harden task. A site with no harden task ships a hardcode; add the task now. Also confirm no harden task is a catch-all ("replace remaining placeholders") — one bounded task per site or per file group.
   - **Cross-group file collision (refactors / multi-consumer changes):** Using the Step 5 affected-files inventory, derive the set of files each group actually edits — including the expansion of catch-all task wording like "rewrite all N consumers" (grep the real paths, do NOT trust the prose count). Intersect every pair of group file-sets. **Any file edited by 2+ groups MUST have those groups on a dependency chain** (`<!-- depends: ... -->`) so their edits to that shared file land in a deterministic order, with the contract-owning group first. Single-repo writes are fully serialized so there is no concurrent clobbering, but a missing dependency can still let the groups run in the wrong order (a consumer edited before the contract it depends on). In multi-repo mode the same file cannot be shared across repos, so collisions only arise within a repo — where serialization already applies; the dependency just fixes the order.

   Fix any issues found inline immediately.

   **b. Structural validation** — read `${CLAUDE_PLUGIN_ROOT}/skills/validate/SKILL.md` → *Validation Rules* now; it holds every ERROR and WARN rule, including the non-obvious ones (empty `specs/<name>/` directories, checkboxes in the handoff section):
   - Read all artifacts and check against all validation rules
   - If any errors found: **fix them immediately** (edit the artifact files to resolve issues)
   - Re-validate until **no ERROR remains** (max 3 rounds to avoid infinite loops). A WARN does not block: fix it when the fix is obvious, otherwise carry it into the Step 9 final summary so the user sees what was left.
   - If ERRORs persist after 3 rounds, report remaining issues in the Step 9 summary and ask user for input

9. **Show final summary**

   ```
   ## Spec Created: <change-name>

   **Location:** feature-spec/changes/<name>/

   ### Artifacts
   - proposal.md — [one-line summary]
   - design.md — [one-line summary, includes domain model + API contract]
   - specs/<cap-1>/spec.md — [one-line summary]
   - specs/<cap-2>/spec.md — [one-line summary]
   - tasks.md — [N tasks in M groups, TDD structure]

   ### Validation
   <✓ PASS — 0 errors（N warnings：<each unfixed WARN, one line>）| ✗ FAIL — N errors left after 3 rounds：<each, one line>>

   <PASS only:> Ready for implementation. Run `/apply <name>` to start.
   ```

10. **Commit spec artifacts**

   In **no-git** and **multi-repo** mode (Step 0 — the multi-repo umbrella is never a git repo), skip this commit entirely — leave the artifacts on disk under `feature-spec/changes/<name>/` and tell the user they are un-committed. Otherwise, stage and commit all generated artifacts following the `conventional-commits` skill (`skills/conventional-commits/SKILL.md`):

   ```bash
   git add feature-spec/changes/<name>/
   git commit -m "docs: propose <change-name>"
   ```

   - Do NOT push to remote
   - `feature-spec/config.yaml` is never created by this skill (Step 2), so it is never part of this commit. Only `/setup` generates it.

**Guardrails**

- **Role separation.** The orchestrator owns the scan, the specs, and `tasks.md`; the architect owns `design.md` (Step 7c/7d). Its design is the baseline for `tasks.md` even where it found more affected files or decided differently than expected — but a design that contradicts a spec THEN clause without a `CONFLICT:` marker is a bug: escalate via AskUserQuestion.
- `config.yaml` context and rules are constraints for YOU, not content for artifact files; every one read in Step 4 is forwarded verbatim to the architect (Step 7c).
- Artifact content in Traditional Chinese; code examples and technical terms in English.

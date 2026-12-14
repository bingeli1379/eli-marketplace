# prompt-workflow

Everything else here helps the AI work on your code. This plugin works on the AI itself —
what it has loaded, what it never uses, and whether the parts you added are any good.

**Two halves, split by what they read.** `/usage-audit` never opens a prompt file; it asks only
whether the thing ever fires. `skill-authoring` / `/review-skill` / `/improve-skill` / `/trim-skills` never rank
by calls; they judge what a prompt file says and whether its procedure holds — `/trim-skills` reads
transcripts only to check that a deletion candidate is really unreached.

## Skills

### `/usage-audit` — Toolset usage audit

On Codex the audit lists enabled skills and configured MCP servers alongside explicit skill injections and completed MCP events in local retained sessions. It deduplicates repeated event IDs. It counts successful commands marked as reading an active skill path separately. A read can be inspection, and other reads can be invisible. It cannot establish implicit invocation counts, lifetime usage or token savings. No removal verdict is inferred.

**Claude Code report**

Counts what your installed MCP servers and skills actually did across the session history on
this machine, then gives each one a verdict. MCP is judged per server, never per tool — which
tools a server offers can only be learned by connecting to it.

**Command only** (`disable-model-invocation: true`) — a passing remark about your setup never
reaches it. The run reads your whole session history, so starting it is your call.

It opens with the cost block: what your skills charge per turn, how much of that never fires, and
how much of *that* a prune actually recovers — the last two differ by whatever sits inside plugins
you are keeping for another route, which no uninstall reaches. Then four tables, in this order:

- **MCP server** — every one of them, ranked by call count, with the zero-call rows in bold. Listing
  only the dead ones cannot show a server *sliding* toward zero, which is the row worth seeing while
  it is still worth keeping. Judged per server, never per tool; a zero-call server is sized as far as
  the run can see (its always-loaded instructions block is a per-turn charge like a skill's
  description, while its tool schemas are knowable only by connecting), and one whose project
  directory is gone is dead config rather than an unused capability. A project-scoped server the
  session window never covered gets no verdict instead of a wrong one, and every zero-call row is
  told how to remove it — the command for its scope, or the hand-edit where no command can run
- **Local skill** — the ones in `~/.claude/skills` that belong to no marketplace, expanded one row
  per skill, because that is the unit you remove them in
- **Plugin@marketplace** — rolled up per plugin, because a plugin arrives and leaves whole. Two cost
  columns: what the plugin weighs, and how much of that its never-fired skills are burning. Each row
  carries a verdict — **該處理** when nothing this run can see has ever been reached, **保留** when it
  is reached another way (another of its skills, or its own MCP server), and **無判定** when the plugin
  holds nothing measurable at all: no skill and no MCP server, or an install path that is gone. A
  plugin that ships only commands or agents is left unjudged rather than retired on evidence never
  taken
- **Keep** — the whole inventory ranked by use, each with what its own description still costs per
  turn: firing is not the same as being worth the charge

Rows are ranked by what they cost per turn, not by how many skills they hold: a model-selectable
skill's description sits in context on every request while its body is lazy-loaded, so thirty terse
skills can be cheaper than six verbose ones. A command-only skill is in context on no request at
all, so it is counted at zero rather than ranked; a disabled plugin is dropped from the inventory
entirely and shows up only as a count beside the fixed-cost figure, saying it was excluded.

A name with usage but nothing installed behind it gets no verdict — this diagnoses the setup you have now, not the one you used to have.

Reports only. Disabling a server is left to you.

### `skill-authoring` — Write-Time Rules for Skills

**Not a command** (`user-invocable: false`) — it has nothing to run. It loads itself before you write or edit a skill, an agent file, the prose they bundle, or a plugin's hook or mod, and carries the authoring rules in **positive** form — how to write so the defect never lands. Derived from what audits and real use kept catching: descriptions that summarize instead of trigger, an example list quietly becoming the agent's whole permitted set, position-shaped names (`step1`, `notes.md`) that die on the first reorder, bare relative paths that resolve against the user's cwd, `name:` drifting from its directory, step handoffs nobody wrote down, an edit that never reached the rule's other five homes, synonym drift that makes one concept read as three, script flags that only preview or redirect what a sentence in the skill could have said, and rules narrated — as an entry in the file's own diary, or as a first-person plan — where a plain statement of what holds was the whole job.

- **Cost has an order** — restructure the flow so the words are unnecessary, then merge near-duplicate wording, then extract what is not always needed, then cut the lecture; never shorten a rule into ambiguity. Trimming prose is the last and smallest lever, not the first
- **Structure over prose** — a sequence gets numbered steps, repeated items get fixed fields, so a missing field shows up as an empty cell instead of hiding inside a paragraph
- **Flow and knowledge separate** — `SKILL.md` carries the procedure (order, branching, handoffs, done-conditions) and names the body of knowledge each step applies; that unit states its rules and never names the step that called it, which is what lets it be swapped without rereading the flow. Extraction still needs a reason — an enumeration the world keeps adding to counts, so does a second owner or a real variant; an imagined one does not
- **State and dependencies** — a skill that writes files or runs git says what a second run does and guards destructive ops; anything it leans on from outside (an argument, a tool or MCP server, a sibling skill, a file) needs a stated absence plan, announced rather than silently skipped
- **Hooks and mods** — build the least powerful mechanism that does the job (permission rule, then settings hook, then mod); a guard that must hold never lives only in a mod, since a mod can override ask rules, hook blocks and, on an unmanaged machine, deny rules; per-turn text stays out of the system prompt so the prompt cache survives; data several sessions write lives in `$.store`, one key per item; a user-installed mod never depends on an event the built-in guard is seated on, a set wider than `classic.*` and printed in the debug log as the guard loads; a `tool.call` hook acting after `next` records what it already acted on, since a parallel batch finishes together; a mod that draws has a text fallback, and its tests prove only what their capture can see, the rest checked in a headless Claude run only from Claude, otherwise reported as skipped
- **Behavior-preserving vs behavior-changing** — a restructure keeps every decision identical; if a behavior changes, the edit has to say which and why, because the diff will not
- Deliberately short — it loads on every skill edit, so every line has to earn its place
- Pairs with `/review-skill` through one shared file: the rules live in the plugin's `references/authoring-rules.md`, which this skill follows while writing and `/review-skill` audits against — each entry carries the rule, what breaks without it, and how the violation is visible (or a `process` mark when it governs the author rather than the file). A rule added there is enforced on both sides with no second copy
- Ends where the work ends: run the repo's structure script, then `/review-skill` on what changed

### `/review-skill` — Skill Audit

Audits prompt files (`.md`) — a skill, an agent, an output style, or the references and templates they bundle — on two levels: whether the prompt still **says** the right thing (the text pass) and whether the procedure it describes actually **behaves** correctly, without duplicated or drifting content around it (the deep lenses).

**One pass, both layers, always — there is no cheap mode.** A change that looks like pure wording is exactly the shape whose blast radius lands in another file, so a pre-judged "text-only" run would skip the lenses precisely where they pay. Cost is controlled by method instead: one read per file serving both layers, Lens B swept grep-first rather than by reading every sibling, and a report that carries findings rather than narration. **Coverage itself is never traded** — a file set too big for one pass is taken a batch at a time, each batch a complete pass, all in the same run until nothing is pending, with one report at the end; only a run that is actually cut off reports what it never reached, as `待審`, never as a skip. `--report-only` surfaces findings without applying fixes.

**Claude-first review architecture.** Claude Code is the authoritative, primary target — the audit optimizes for Claude effectiveness and treats Claude-specific features (`${CLAUDE_PLUGIN_ROOT}` / `${CLAUDE_SKILL_DIR}`, bang-backtick context injection, `Task` / subagent dispatch, `$ARGUMENTS`, `hooks`, `model:` / `effort:`) as correct and intended — **not** as portability liabilities to genericize away. The [Agent Skills open standard](https://agentskills.io) (`name` + `description` + plain markdown) is the portable baseline you get for free; cross-harness support (Codex, etc.) is the job of a downstream build/compile step that transforms this authoritative source, never of degrading the source itself.

- **Text pass** (criteria a–z): instruction completeness, code examples, templates, guardrails, cross-agent / cross-file consistency, context bloat, hardcoded values, reference path integrity, wording contradictions, steering effectiveness. Findings rated **SAFE** / **RISKY** / **BROKEN** / **NOTE**, auto-fixed until every file passes, max 3 rounds
- **Lens A — procedural logic**: traces the described procedure as a state machine and finds where execution breaks — non-idempotent resume, step-ordering that destroys state a later step needs, cross-step contradictions, broken invariants, unhandled edge cases (crash mid-step, empty input, multi-repo, no-git), dependency-graph gaps, destructive-op / data-loss paths, and an insertion that invalidates its own neighbour
- **Lens B — duplication & SSOT**: substantial blocks copied across files, concepts with no canonical home, and a changed rule left half-applied. Swept grep-first from distinctive tokens in the change — cheaper and more accurate than reading every sibling
- Lens findings are rated **CONFIRMED** (a concrete failing scenario was traced) or **PLAUSIBLE**, ranked by severity, with the input → wrong-outcome scenario spelled out
- **Fix by default** — text findings are fixed without asking, and a lens fix resting on a design choice is decided and applied too, then reported under `我做的抉擇` for you to overrule; only a fact living outside every readable file is escalated as a question. Pass `--report-only` to only surface findings without touching files
- Claude-correctness checks: bundled-file read instructions must use `${CLAUDE_PLUGIN_ROOT}/` (plugin-level) or `${CLAUDE_SKILL_DIR}/` (skill-own) — a bare relative path resolves against the user's working directory, not the skill dir; `name:` must equal the skill's parent directory; `model:` / `effort:` belong only on *dispatched* subagents, not on an agent the main session adopts as a persona (it inherits the session)
- Report language: Traditional Chinese (technical terms in English)

### `/improve-skill` — Improve Skills from Real Usage

Usage-driven and cross-repo. When anything a plugin ships — a skill, an output style or persona, an agent, a hook — misbehaves, misses a case, or feels clunky while you use it as a tool in *another* project, `/improve-skill` reads what went wrong in the session and patches that target's source in the local marketplace repo that owns it — the git working copy, **not** the installed cache — then validates the edits via `/review-skill` and the structure check, and fixes whatever they flag before handing off.

- Resolves each target's owning marketplace repo path from the current checkout, local marketplace registration or your `AGENTS.md` on Codex, or `~/.claude/CLAUDE.md` on Claude Code (asks once and offers to record it if missing; a bare sweep skips assets with no local source instead of asking); one run may span several repos, and each is edited, validated, and handed off separately
- Run it bare (or just ask it to find what to improve) and it sweeps every maintained skill, agent, output style, and hook the session used, reporting a verdict for each — not only the first problem it spots
- Ranks the changeset and applies it — no confirm gate; the report says what it decided. Routes durable preferences to memory / `CLAUDE.md` instead of editing a skill
- Evidence-driven — only fixes things that actually went wrong when the skill was used, not speculative polish. That includes a skill that never loaded when your request matched its purpose (the fix is its description's trigger wording, in the phrasing you typed) and a fact you had to hand over that a tool in the session could have fetched
- A defect a script can detect (a name that does not match its directory, a path that resolves to nothing, a value over a harness cap) extends the repo's structure script instead of adding a prose rule, and the new check is run against a copy that reproduces the defect to see it fail
- Does **not** commit, push, or reinstall the plugin — you do those afterward so the fix goes live
- Report language: Traditional Chinese (technical terms in English)

### `/trim-skills` — Trim What Your Skills No Longer Need

When the model under your skills gets stronger, rules written against a weaker one become drag; and one-point edits leave text, scripts, templates and config behind that nothing reaches any more. `/trim-skills` finds both in one skill, one plugin, or every skill a local repo authors, and removes them once you approve.

- Slices the scope and audits each slice in parallel, report-only; every candidate carries a named deletion reason from the shared authoring catalogue, and a rule with a recorded failure behind it is never one
- Classifies every bundled file by how it is reached — by name, by module import, through a glob or an assembled path, or only in your transcripts — so a file is a deletion candidate only when none of the four reach it; the dynamic and transcript-only ones come back as your call, with the evidence
- Checks high-impact claims before reporting. Claude transcript counts cover only the retained window. Missing usage evidence in another harness cannot justify deletion
- Stops at a report: what goes, what a deletion also fixes, the clauses in your own authoring rules that would block the trim, and what it will not take, then waits for your approval. Pass `--report-only` to end at the report with no approval step; that mode also runs on a dirty tree
- On approval, edits per slice, then runs a fresh-eyes `/review-skill` pass over every changed file, because the trim itself is what introduces defects
- When a touched plugin ships an eval suite, compares the base commit and trimmed tree with the current engine, reports score drops and names any missing comparison. An unavailable engine never triggers a provider switch
- Upstream-synced skill bodies are out of scope; does **not** commit or release
- Report language: Traditional Chinese (technical terms in English)

## Not this plugin

Generating a commit message or cutting a release is `dev-workflow`'s job — that plugin works on
your code, this one works on the setup that writes it.

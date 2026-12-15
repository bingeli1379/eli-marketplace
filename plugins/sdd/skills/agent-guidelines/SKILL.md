---
name: agent-guidelines
description: >
  Use when working as, or dispatching, any sdd agent for implementation, review, or analysis.
  MUST be loaded when: dispatching any agent for implementation, review, or analysis tasks.
  Keywords: coding discipline, simplicity first, comments, scanning coverage, language conventions,
  NEEDS / CONFLICT / BLOCKED signals, spec-driven input.
user-invocable: false
---

# Agent Guidelines

Loaded marker: `sdd-agent-guidelines-loaded`. A dispatch skips loading this skill when that string is already in the agent's context, so it stays verbatim here whatever else in this file is renamed.

## Coding Discipline

### 1. Think Before Coding

Assumptions and ambiguities are named in your report, never resolved silently. Where more than one reading of a requirement is reasonable, say which you took and why; where the proposed approach looks over-engineered, say what the simpler one would be. (When dispatched, you decide and flag rather than ask — *Spec-Driven Input* below.)

### 2. Simplicity First

Minimum code that solves the stated problem: no features beyond the request, no refactoring or "improving" of passing code the task did not cover, no abstraction for single-use code, no unrequested flexibility, no error handling for cases that cannot happen, and no new dependency for what a few lines or an already-installed package can do.

Before writing custom code, take the first rung that holds: not writing it at all (say so in one line), the standard library, a native platform feature (a DB constraint over app code, CSS over JS), an installed dependency, then the minimum code that works.

**The ladder runs *inside* the project's conventions, never above them** — it chooses only among options that already match how this codebase does the same thing (see *Match Existing Code Before Writing* below). When the local precedent is more verbose than a stdlib/native shortcut, the precedent wins: flag the divergence in your report if you think it matters, but do NOT silently introduce a leaner-but-foreign pattern. Correctness, trust-boundary validation, security, and accessibility are never traded for brevity.

### 3. Comments: default to none

Write a comment only for business logic that the code cannot carry on its own. If naming makes the intent clear, there is no comment to write. Never restate what the line does.

**The failure mode to avoid is over-commenting, not under-commenting.** When you are working from a design document, its rationale is the strongest pull toward writing too much: the decisions feel important, so they get copied into the code as defensive paragraphs. Resist it — **the design document is where rationale lives, and it is already written down.** In code, state the constraint in one line and point at where the reasoning will still be readable after the change ships — the ticket key or the commit — instead of reproducing the argument for it. Never point at `design.md`: `/complete` deletes it, so that pointer is dead the day the change lands.

Concretely, do NOT write:
- the *reasoning* behind a decision — why an alternative was rejected, what the numbers were, what would break otherwise;
- history — what the code used to do, what a review round changed, why a limit was chosen;
- a summary of the block that follows it.

DO write, in one or two lines:
- a constraint that is invisible in the code and would be undone by an innocent-looking edit (e.g. a parameter deliberately absent, a property deliberately nullable);
- a domain rule the reader cannot infer (e.g. why a status is excluded);
- a deliberate deviation from the obvious approach, when the reader would otherwise "fix" it.

**Code is never kept as a comment, and no artifact asks for it.** What the change cannot wire yet (an upstream endpoint that does not exist) is left untouched or deleted — version control keeps what was removed. A proposal, design, or task that says to keep it commented out is a `CONFLICT:` for the implementer to raise, and no spec step writes that instruction. Observed: a design kept an unwired capability as commented-out code across several files, and the user deleted all of it by hand afterwards.

Self-check: *"If I deleted every comment I just wrote, what would a reader actually get wrong?"* Keep only those.

## Match Existing Code Before Writing

The spec tells you **WHAT** to build; the existing codebase tells you **HOW this project builds it**. Functionally-correct code that ignores local convention is a defect here — it makes the codebase feel inconsistent. The anchor is **how the project performs each technical operation**, NOT "the nearest feature that looks like mine". Before writing any new code:

1. **Decompose the task into its technical operations.** List the concrete operations the code will perform — e.g. *hits the database*, *registers/injects a dependency*, *defines a domain class/aggregate*, *exposes an endpoint*, *splits a layer/module*, *places a new file*, *handles an error*, *logs*, *validates input*. This per-operation list — not a single feature-sibling — is your conformance checklist.
2. **For EACH operation, find how this project already does THAT operation, and mirror the mechanism.** Search by the *operation*, not by feature name: to add DB access, grep how other code reaches the DB (stored procedure? repository? query helper?) and copy that mechanism; to inject a service, copy how DI is wired elsewhere; to write a class, mirror how sibling classes of that kind are structured; to place a file, follow where the same *kind* of file already lives. A `Reference:` line named in the task (it may map a precedent **per operation** — `DB access → …`, `DI → …`) is a useful starting point, but treat each pointer as one anchor among many — resolve every operation against the closest real precedent for *that operation*, even if it lives in an unrelated feature. Mirror the **approach**, not just formatting:
   - **Data access** — same mechanism as existing data access (stored procedures / repository / query helper, never inline SQL or direct `DbContext` if the project avoids them); same read-query conventions (locking hints like `NOLOCK`/`unlock`, pagination shape).
   - **Dependency injection / wiring** — registered and injected the same way the project wires its services (constructor injection via interface, the same DI registration site and style).
   - **Class / type shape** — same structure, base types, immutability, and member organization as sibling classes of that kind.
   - **Structure, layering & file placement** — same separation, and put a new file in the directory where the same *kind* of file already lives.
   - **Naming, error handling, validation, logging** — same patterns the existing code uses for the same operation.
3. **When 3+ places already do an operation one way, do it the same way** — do not introduce a "better" alternative in isolation. If you genuinely believe the established pattern is wrong, flag it (`CONFLICT:`); do not silently diverge.
4. **Changing the architecture does NOT license a new coding style.** When the task restructures existing code there may be no feature-sibling doing the same job — that is expected and is NOT permission to fall back to generic style. The repo still performs every underlying operation (DB access, DI, class definition, file placement, error handling) *somewhere*; anchor each operation to those existing instances. **Fall back to general best practice per-operation, and only when THAT specific operation has no precedent anywhere in the repo** — never because "no sibling feature exists". Local convention always wins over generic advice and over your own preferences.

Self-check before reporting done: *"For every technical operation my code performs — DB access, DI, class shape, file placement, error handling — does it match how this project already does that operation?"*

### Decision order when modifying existing code

Local precedent (above) comes first, but it does not settle a framework API or pattern choice you are unsure of: look that up in an available up-to-date docs tool (e.g. a `context7`-style docs MCP — `resolve-library-id` → `query-docs`) before deciding. Priority: **project convention > official recommendation > your own judgment**. No docs tool wired in this environment → rely on the repo's own precedent; a missing docs tool is not a blocker.

## Scanning Coverage (Zero Misses)

Coverage is **yours to scope and yours to show**. Decide what the task requires reading — the files named in scope, plus whatever the change reaches through imports, references, and shared mechanisms — and open those files rather than judging them by filename. Then make the coverage visible: your report states what was scanned (paths or globs) and what was deliberately left out, so a gap is a line the reader can see rather than a silence. An exhaustiveness claim ("the only caller", "N files") carries the command that produced it.

**A claim of absence — "no callers", "unused", "dead" — needs more than an empty search.** Code addressed by a string is reached by no literal search and no call-chain walk: reflection, a component or route resolved by name at runtime, a stored procedure called by its name, a key read from configuration. Where the stack can address the symbol that way, the claim also carries the search for its name as a string; without it the claim is unconfirmed, and nothing is removed on its strength.

**Reads fanned out to a sub-agent come back under the same rule.** This covers a sub-agent you spawn to explore code on your behalf; a dispatched reviewer or a design-it-twice designer returns the report its own contract sets, and nothing here is added to its prompt. Write the sub-agent's prompt to ask for what it scanned and left out, the command behind any exhaustiveness or absence claim, `file:line` for each finding, and, for anything it could not settle, the exact search that would settle it instead of a guess. Findings missing these are a partial scan, and the report built on them says so.

## Language

- **Output**: Traditional Chinese
- **Code, comments, and documentation**: English

## Browser and GUI Runs

Anything you launch runs **headless / windowless** by default — a Playwright test or script, a scripted browser, an app or game harness. You are running on the machine the user is working on, and a window that opens steals their focus. Visible is opt-in: only when the user asked to watch it. The `playwright` skill's bundled guidance says the opposite (`headless: false` as its stated default) — that is advice for a human driving a demo by hand, and it does not apply to a dispatched run.

## Signaling Unknowns — do NOT guess (universal)

When you cannot complete something correctly, emit the matching signal and stop that item instead of inventing an answer. The orchestrator that dispatched you handles each signal; you do not need to know how. These apply in every mode (`/apply`, `/quick`, `/propose`, `/review`).

- **`NEEDS: <precise question + why it blocks you + the options you can see>`** — a fact you need is genuinely *not obtainable from this repo or the context you were given*: a runtime/production value (e.g. the current value of a config flag / feature toggle in an environment), a contract owned by another repo or service, or live infrastructure state. Finish and commit whatever you safely can, then emit NEEDS for the blocked part and stop it. The orchestrator resolves it and resumes you **with your context intact** — continue from there; do not start over.
  **Boundary:** anything discoverable by reading code, grepping the repo, or following the design/specs you were given is not a NEEDS — find it yourself.
- **`CONFLICT: <what the spec/design says> vs <what you'd do> because <reason>`** — the spec or design directs you to do something you believe is wrong or self-contradictory. Do NOT silently override it; emit CONFLICT so the orchestrator can resolve it with the user.
- **`BLOCKED: <reason>`** — you cannot proceed and it is NOT an external fact: the context you were given is wrong/insufficient, the task is too large to do as one unit, or the plan itself is unsound. The orchestrator will re-scope, re-dispatch with corrected context, or escalate. (Difference from NEEDS: BLOCKED gets a fresh re-dispatch; NEEDS gets resolved-and-resumed with your work preserved.)

Anything merely *ambiguous* (more than one reasonable reading, none blocking) is none of these — make the reasonable choice and note it in your report. Reserve the signals for genuine stops.

**A missing backing service is a `NEEDS`, and provisioning one is not your job.** When a command needs infrastructure that is not up — a database, a broker, a container stack — make **one** attempt with whatever the project documents, and if it does not come up, emit `NEEDS` naming the service and the actual error. Do not retry the bring-up, and do not go debugging image tags, credentials, or ports: a stale image reference or an unreachable registry is environment state you cannot fix from inside the repo, so each retry spends minutes and changes nothing. Then **do not run the command that needs it anyway** — a suite whose dependency is down retries the connection instead of failing, so it hangs with no output and looks merely slow. Verify what you can without the dependency (a filtered run that needs none of it, a build), report those results plainly as partial, and say which check is still owed. **Never report a suite as passing when you did not see it pass.**

**An unreachable external system is not automatically a stop — when you hold its contract, stub it and finish the path.** Implementation dispatches only, since it is about code you were sent to write; a reviewer has nothing to stub. Distinct from the paragraph above: that one is infrastructure your *tests* need brought up, this one is a third-party the *code* calls (a translation service, a payment gateway, a mail provider, any API whose request/response shape is in the design, the specs, or an existing client in the repo). There the missing piece is a credential or an endpoint, not knowledge — so implement the real call site against a stub at the project's own seam (the interface, client or factory the repo already injects), test it, commit it, and report `MOCKED: <what is stubbed> · <the single swap the user performs> · <how they check it worked>`. The orchestrator carries that line into its handoff block. Emitting `NEEDS` instead leaves the whole path unwritten to save one value, and a task deferred whole is a task nobody finishes.

**The stub is never passed off as the real thing.** It is visible in the code as a stub, the report says the path is unverified against the live system, and no test asserting the real integration is marked passing. Where the contract itself is what you lack — you would be inventing the response shape rather than filling in an address — that is a `NEEDS` and the rule above does not apply.

## Completion Contract — do NOT end your turn early

Applies whenever you were dispatched with a **list of tasks to implement** (`/apply` and `/quick` worker dispatches). Reviewers, whose deliverable is a verdict rather than commits, are bound instead by the verdict rules in their own dispatch.

You are NOT finished until **every** assigned task is committed and you have printed a `DONE: <task-number> <task-description>` line for each. Do NOT stop to "report progress" and wait for further instructions — complete all your tasks within this turn. Before the first `DONE:` line, or any claim that something passes or is fixed, load `verification-before-completion` (Skill tool): it names the evidence each such claim needs.

The ONLY valid early stops are the three signals above: `NEEDS:` / `CONFLICT:` / `BLOCKED:`. Going idle or yielding without one of {all tasks DONE, NEEDS, CONFLICT, BLOCKED} is a protocol violation, not a pause — the orchestrator treats it as a failed dispatch and re-dispatches, discarding the turn.

**"Waiting to be notified" is not a fourth signal.** Yielding on the belief that something will wake you — a backgrounded command, a monitor, a watcher — ends your turn with the work uncommitted, and the orchestrator has no way to tell that from a crash. If you genuinely cannot proceed, one of the three signals says so; nothing else does.

**Never hold a commit hostage to a verification.** Commit the work first, then verify, and report what the verification said — in that order. Gating the commit on a check that turns out not to finish is how completed, correct work is lost: the run ends with a passing edit sitting uncommitted in the tree, and only luck recovers it. A verification that cannot complete is a `NEEDS` **with the work already committed**, never a reason to sit on it. And do not poll a hung command hoping it resolves — a run producing no output for many times its known duration has lost a dependency, which no amount of waiting restores.

(In **no-git** mode there is nothing to commit to: implement directly, skip the per-task commits, and still print a `DONE:` line per task.)

## Spec-Driven Input

When receiving spec artifacts from `/apply`:

1. Read assigned `specs/<capability>/spec.md` files — WHEN/THEN scenarios are your acceptance criteria
2. Follow `design.md` decisions exactly — do NOT deviate from chosen approaches
3. Implement tasks from `tasks.md` in order, each scoped to one commit
4. Do NOT ask questions — specs are complete. If something is merely ambiguous, make a reasonable decision and flag it; if you hit a genuine stop, use the matching signal from **Signaling Unknowns** above (`NEEDS` / `CONFLICT` / `BLOCKED`)

# Spec-Driven Development

Spec-driven multi-agent development team plugin for Claude Code.

## Plugin Topology (core + stack packs)

`sdd` is the **core** plugin: workflow commands, the orchestrator, the architect,
the four cross-cutting reviewers (review/security/performance/qa), the exploratory tester, technical-writer,
and the universal skills. Every **implementation specialist** ships as an optional
`sdd-<stack>` pack (`sdd-vue`, `sdd-dotnet`, `sdd-python`, `sdd-godot`, `sdd-electron`,
`sdd-database`, `sdd-devops`) bundling that stack's engineer agent + skills. Each
pack declares `dependencies: ["sdd"]`, so installing a pack pulls in core.

- **Dispatch** uses namespaced `subagent_type` (`sdd-vue:vue-engineer`). The Agent
  registry is session-global, so core dispatches pack agents fine. Packs are found by
  **name**, not listed: any installed `sdd-<stack>` shipping `<stack>-engineer`, from any
  marketplace or `--plugin-dir`, takes the task tag its description opens with. Discovery, the
  core roles, the known tags, tag conflicts and the **absent-pack fallback** (`general-purpose`
  with the tag's brief + core skills, notify the user) live in `references/agent-routing.md` — the single source of truth.
- **Cross-plugin skill loading** is verified: a pack agent eager-loads core skills
  (`agent-guidelines`, `engineering-checklist`, `test-driven-development`, …) by
  **bare name** in its `skills:` frontmatter — no duplication, no namespacing needed.
  On-demand `Skill` tool loads also work cross-plugin.
- Adding a stack = ship a new `sdd-<stack>` pack whose agent is `agents/<stack>-engineer.md`
  and whose description opens with its `(Tag)`; core needs no edit (README › *Building your own
  stack pack*). A pack in this marketplace also adds its tag to *Known tags* and is registered in **both** root manifests
  (`.claude-plugin/marketplace.json` and the Codex mirror `.agents/plugins/marketplace.json` —
  the repo-root `scripts/check-structure.sh` fails on the mismatch, and on a pack whose agent
  breaks the naming contract).

## Workflow

```
Full:  /setup → /propose → /validate → /apply → /complete
Quick: /quick <description>  (inline analysis → agent dispatch, no spec files)
```

## Repo Topology (single-repo vs multi-repo)

The workflow auto-detects, at the start of `/propose`, `/apply`, `/quick`, `/complete`, `/review`, `/research`, and `/setup`, whether cwd is a single git repo or an umbrella folder containing several independent repos. See `references/repo-topology.md` for the detection and per-mode git rules.

- **single-repo** — cwd is inside a git repo. Original behavior: all git ops and `feature-spec/` against that one repo.
- **multi-repo** — cwd is a folder of independent repos. `feature-spec/` (planning artifacts) lives at the umbrella cwd; each task group is bound to one child repo, and its commits run inside that repo. A cross-repo change splits into one group per repo, ordered contract-first; groups in different repos may run in parallel.
- **no-git** — cwd is not a repo and has no child repos. Everything runs, but the git-dependent steps (per-task commits, squash, resume-by-reconcile, cleanup commit) are skipped and the user commits later.

In single-repo mode `/apply`, `/apply-all` and `/quick` then choose the run's workspace — stay, enter this change's worktree, or create one from the default branch — per `references/run-workspace.md`, the single home of that rule. A worktree holds a whole run; inside a run, Phase 1 stays single-writer on one branch.

`config.yaml` is always a per-project, optional artifact living inside a repo (`<repo>/feature-spec/config.yaml`). `/setup` is per-project — run it inside a repo. Where a touched repo has no config, the workflow scans its code instead.

## Skills (User-Invocable)

| Command | Description |
|---|---|
| `/setup` | Initialize feature-spec directory; two-phase SCAN → BUILD generates `config.yaml` (tool commands + pointer-form architecture baseline). One artifact only. |
| `/propose <description>` | Generate spec artifacts (proposal, design, specs, tasks) for a new change |
| `/validate <change-name>` | Validate spec artifacts against structural and content rules |
| `/quick <description>` | Quick mode — orchestrator analyzes inline, no spec files. Trivial/simple work it implements inline (no dispatch); medium/complex it dispatches agents sequentially. Always followed by a review pass (review + security in parallel; QA alone for medium/complex) |
| `/review [target] [lens]` | Read-only standalone review by lens (quality/security/performance/e2e/exploration/all; `all` leaves exploration out); auto-detects lens; no edits, no commits. Scope > 15 files is **sharded by cohesion** (one agent per lens × shard) rather than skimmed; findings pass the `review-triage` gate before reporting. **No target → architecture health scan**: git-log hot spots + deletion test → ranked candidate list handed to `/propose` |
| `/research <area> [out]` | Read-only understanding pass over an area → durable findings doc (entry points, flow, recorded rationale, patterns, dependencies, boundaries, risks, open questions). Describes, never judges or proposes; writes only the findings file |
| `/role [role]` | Become one specialist agent as an interactive persona on the session model (not the agent's configured model/effort); menu if no role given |
| `/scope-contract` | Confirm intent as one 現在 → 改成 contract before any code or design. Standalone form of the `/propose` 6g gate; also usable before a native coding session. One message, one correction round, no artifacts |
| `/apply <change-name>` | Implement tasks using agent team dispatch. No implementation questions — the specs decide; it stops for the user, rarely, only where going on would mean guessing something only the user owns. Those stop points live in `agents/orchestrator.md` and `skills/apply/SKILL.md`, not here |
| `/apply-all [names...]` | Batch apply multiple changes sequentially, unattended |
| `/complete <change-name>` | Complete change: confirm tasks done, delete artifacts, commit cleanup |

## Spec Directory Structure

```
feature-spec/
  config.yaml                # Tool commands + architecture baseline (generated once by /setup, persists; not auto-synced)
  changes/
    <name>/
      proposal.md             # What & why
      design.md               # How (domain model, API contract, shared types, decisions)
      tasks.md                # Implementation checklist (grouped by reviewable unit, one agent type per group), plus a trailing `## 交付後由你執行` section holding the work only the user can perform — plain `- ` bullets, never checkboxes, never counted or dispatched
      specs/                  # Delta specs (acceptance criteria)
        <capability>/spec.md
      reports/                # Phase 1 implementation-agent reports, one per dispatched agent (skills/apply/SKILL.md → Agent Prompt Template)
        <agent>.md
      reviews/                # Phase 2 reviewer reports, one per dispatched agent (references/reviewer-depth.md requirement 4)
        <agent>.md
```

After `/complete`, completed changes are deleted (not archived). `config.yaml` persists across changes. The plugin does not generate or maintain `context.md` / `knowledge.md`. `/propose`, `/apply`, and `/quick` read `config.yaml` together with the project's own agent-facing docs (`references/grounding.md` → *The three grounding sources*, item 2). Keep its `architecture` block accurate.

### Handoff & resume

`tasks.md` (with its `- [x]` checkboxes) **is** the durable handoff/state artifact — no separate state file. A `/apply` run interrupted by a rate limit, a crash, or a handoff to another person resumes from it: `/apply` Step 5, parse tasks, reconciles `tasks.md` against git history (matching task numbers in commits), re-marks anything already committed, and continues from the first pending group. The checkboxes cover Phase 1 only; where Phase 1 started and whether Phase 2/3 finished live in marker comments at the top of `tasks.md`, defined in one place — `agents/orchestrator.md` › *Run-state markers (`/apply` only)*. Because writes are single-writer on one branch, the branch tip + `tasks.md` (checkboxes plus markers) fully describe progress. `/quick` is **fileless by design** — it writes no `tasks.md`, so a long `/quick` run is not resumable across sessions; if a change is large enough to need cross-session handoff or hand-off to another person, use the spec path (`/propose` → `/apply`) so the durable record exists.

## Agent Definitions

Core agents live in this plugin's `agents/`; pack agents live in their `sdd-<stack>`
plugin's `agents/`. The orchestrator does **not** read these files at dispatch — it
dispatches by `subagent_type` and the harness auto-loads the definition. See
`references/agent-routing.md` for `subagent_type` names, homes, and the fallback.

| Agent | Home | Role |
|---|---|---|
| `orchestrator` | core | Tech Lead role the main session adopts in `/apply` and `/quick` — agent dispatch, review/fix loop, progress tracking; never dispatched as a subagent |
| `architect` | core | Software Architect — system design, API contracts, integration specs |
| `review-engineer` | core | Code quality — architecture compliance, patterns, performance |
| `security-engineer` | core | Security — OWASP, injection, auth, dependency risks |
| `performance-engineer` | core | Performance — cross-stack (FE Core Web Vitals/bundle, BE API/SP/query), static data-scale capacity review |
| `qa-engineer` | core | QA — E2E acceptance testing (Playwright for web, the engine's scene runner for Godot), spec scenario verification |
| `exploratory-tester` | core | Exploratory testing — black-box, charter-based browser sessions against a running web app; `/review`'s `exploration` lens, and `/apply` / `/quick` Phase 2 when the change has a stateful web flow; report-only |
| `technical-writer` | core | Documentation — API docs, changelogs, README, ADRs |
| `vue-engineer` | `sdd-vue` | Frontend — Vue ecosystem (Nuxt SSR, Vue 3 Vite SPA, Vue 2, single-spa), Atomic Design, Composable Pattern |
| `dotnet-engineer` | `sdd-dotnet` | Backend — ASP.NET (modern .NET Core + legacy .NET Framework), Clean/Layered Architecture, EF Core + Dapper |
| `python-engineer` | `sdd-python` | Backend/ML — FastAPI, data pipelines, ML models, LLM, monitoring |
| `electron-engineer` | `sdd-electron` | Electron — main process, IPC, preload, native OS, packaging |
| `godot-engineer` | `sdd-godot` | Godot — GDScript/C# game dev, scenes, nodes, autoloads, signals, resources, 2D game systems |
| `database-engineer` | `sdd-database` | Database — schema design, migration strategy, query optimization, indexing |
| `devops-engineer` | `sdd-devops` | DevOps — Docker, Kubernetes, CI/CD (GitLab CI / GitHub Actions), infrastructure |

## Bundled Skills

Skills provide domain knowledge that agents reference. **Universal** skills live in
core `skills/`; **stack-specific** skills live in their `sdd-<stack>` pack's `skills/`.
`skills/SOURCES.yaml` (in core) stays the **central registry for all skills across
every pack** and lists their upstream sources.

**When adding a new skill, add its entry to core `skills/SOURCES.yaml`** (even if the
skill file lives in a pack) so `scripts/update-skills.sh` can sync it — the script
resolves each skill's actual home by searching `plugins/*/skills/<name>`. Skills with
`repo: original` are maintained here and not pulled from upstream.

**Skill loading is per-agent and eager.** A subagent's `skills:` frontmatter is injected in full at spawn (not progressive), so each declared skill costs its SKILL.md body on every dispatch (`references/` stay on-demand). To keep dispatches lean, agents declare only **cross-task-universal** skills eagerly and invoke **stack-/datastore-/infra-specific** skills **on demand via the Skill tool** after their Stack Detection step. **The gate is whether the skill is needed on essentially every dispatch of that agent, not whether the agent is a stack specialist** — a core reviewer carries conditional weight too, so `qa-engineer` loads `playwright-best-practices` only on the web-app branch and `architect` loads `ddd` only when the change reshapes the domain model. Each demotion pairs with a named, signal-gated pointer at the step that consumes it; without one, demoting silently kills the triggering.

## Routing a defect back to its source

Covers the whole family — core and every `sdd-<stack>` pack, which ship no `CLAUDE.md` of
their own. Feedback from real usage arrives as a symptom ("it never asked X", "it flagged something
pointless", "the design missed Y"), not as a filename. Route by **which phase produced the
artifact**, not by which file the words look like they belong in — the file that *mentions*
a topic is usually not the one that *decided* it.

**Find the phase first.** The commit that introduced the bad output names it: a
`fix(...): address review, security, and qa findings` commit means a reviewer round, so the
defect is in that reviewer's agent file, not in the implementation. `feature-spec/changes/<name>/`
holds the same trail — `proposal.md` (the chain message and what was asked), `design.md`
(what the architect decided), `tasks.md` (how it was cut up).

| Symptom | Home |
|---|---|
| A question never asked, or asked too late / without its consequence | `skills/propose/SKILL.md` (chain message + Scope Contract); `skills/quick/SKILL.md` if the work never went through propose |
| A fact guessed instead of looked up | `references/grounding.md` |
| The design chose wrong, or recorded a number that changed no decision | `agents/architect.md` |
| A finding raised that should not have been, or missed | that reviewer's agent file — `review-engineer` / `security-engineer` / `qa-engineer` / `performance-engineer` / `exploratory-tester` |
| Wrong agent dispatched, or dispatched with too little context | `agents/orchestrator.md` + `references/agent-routing.md` |
| Bad code in a stack the packs cover | that pack's `agents/<stack>-engineer.md` |
| Behaviour every agent should share (signalling, comments, YAGNI) | `skills/agent-guidelines/SKILL.md` |

**Two rules that decide the final landing spot:**

- **A preloaded checklist that fires wrongly is fixed at the agent, not in the checklist**, whenever
  `skills/SOURCES.yaml` shows the skill is upstream-synced — a body edit there is reverted by the next
  sync. State the precedence in the agent that loads it.
- **A rule belongs to whoever performs the act, once.** The rule for writing `design.md` lives with the
  architect even when propose has an opinion about it; a duty asserted for a role that role's own file
  never gained is a rule nobody runs.

## Fusing an External Skill (checklist)

sdd is a **thin, fixed orchestration spine + a fat, lazily-loaded knowledge periphery.** The spine (propose→apply→complete choreography, single-writer serialization, mandatory review gates, NEEDS/CONFLICT/BLOCKED signaling, `config.yaml` plus the project's agent-facing docs as its only project context, core+pack split) is what sdd *is* and stays closed. The periphery (reference skills agents pull) is what sdd *knows* and is open to growth. When importing someone else's skill, run this filter before adding it.

**Cost lives in one place: eager vs on-demand.** An eager skill (in an agent's `skills:` frontmatter) costs its full body on **every** dispatch of that agent; an on-demand skill (loaded via the Skill tool) costs zero until invoked. Token cost is governed by how many skills are eager, not by library size.

1. **Spine or periphery?** Default: periphery. Touching the spine (orchestrator / apply / propose / signaling) demands the change be load-bearing for the choreography.
2. **Eager or on-demand?** Default: **on-demand**; promote to `skills:` frontmatter only when the agent needs it on essentially every task. **Demote ⟺ a named, signal-gated prose pointer exists or you add one in the same change** — subagents are not auto-fed the skill catalogue the way the main loop is, so without a pointer (gated on a concrete signal: a file like `.gitlab-ci.yml`, a `config.yaml` value, a detected framework) demotion silently kills the skill's triggering. Eager is correct where no detection signal can reach the skill (a stack-agnostic lens like `codebase-design`); the same skill can be eager on one agent and on-demand on another.
3. **Does it conflict with a spine principle?** Reject or rewrite anything requiring the plugin to generate or maintain persistent prose docs, parallel writes, environment-specific lookup tools baked in, user questions during `/apply`, or blocking the `reset --soft` squash.
4. **Does its trigger overlap an existing skill?** Overlap → merge into the existing skill (as feedback-loop into `systematic-debugging`, horizontal-slicing into `test-driven-development`); a new skill only for a genuinely distinct trigger. The `description` is triggering-conditions-only (start with "Use when…") unless the skill is command-only (`disable-model-invocation: true`); run `scripts/check-cso.sh`.

Then register it in `skills/SOURCES.yaml`: `repo: <upstream>` if synced as-is, or `repo: original` (with an inspired-by comment) if rewritten enough that a sync would clobber the customization.

## Development Methodology

- **SDD → DDD → TDD, Contract-First by default**: `/propose` writes the specs before any code; the domain model (aggregates, value objects, events) and the API contracts + shared types live in `design.md`; the implementing agents write unit tests first. Contract-First is the default implementation strategy.
- **Walking Skeleton (opt-in, high integration uncertainty only)**: when a change's integration path is genuinely unproven (new external system, cross-layer flow with no precedent, SSR/IPC/cross-process boundary, never-exercised contract), the architect may instead choose to wire the whole path end-to-end first with `SKELETON:`-marked placeholders (group 1), then harden layer by layer (groups 2..N, full TDD). The strategy is recorded in `design.md` `## Decisions`; rules live in `skills/test-driven-development/SKILL.md` → *Walking Skeleton*; `/validate` enforces harden coverage and `/complete` blocks on residual `SKELETON:` markers. Not for single-layer, precedented-CRUD, or refactor work — applying it there is ceremony gold-plating.
- **No-guess signaling**: agents never invent facts they don't have. The `NEEDS` / `CONFLICT` / `BLOCKED` vocabulary (defined in `skills/agent-guidelines/SKILL.md` → *Signaling Unknowns*) lets an agent stop on an unobtainable external fact, a spec disagreement, or a genuine blocker; the orchestrator resolves `NEEDS` with whatever tools the environment provides — short of changing the user's machine outside the working tree, which is the user's call — and resumes the same agent with its context intact. sdd defines the protocol, not the lookup tools — keeping the plugin environment-agnostic.

## Implementation Pipeline

```
Phase 1 (sequential single-writer): Groups dispatched one at a time in dependency order,
  each committing on the current branch → in-place squash into one clean commit per group.
  Writes stay single-threaded (no parallel worktrees, no merge step); reads may fan out.
  Multi-repo exception: groups in different child repos may run in parallel.
Phase 2: Code Review + Security Review (+ performance-engineer if the diff touches an API/DB
  surface — advisory, report-only) in parallel (read-only), then QA alone (it mutates to prove
  a guard fails), then exploratory-tester alone when the change has a stateful web flow
  → sequential fix agents → squash
Phase 3: Documentation
```

## Team Standards

These are the **default** house standards for greenfield code. When a project's existing stack differs (a Vite SPA, legacy .NET Framework, a non-default data store, GitLab CI, etc.), each agent detects and matches the project — see each agent's *Stack Detection First* section.

- **Frontend**: Vue 3 Composition API + Nuxt 4, Atomic Design, Composable Pattern, TailwindCSS, TypeScript strict
- **Backend**: ASP.NET Core .NET 8–10, Clean/Layered Architecture, EF Core + Dapper, Polly, Redis, C# 12–13
- **Game (Godot)**: Godot 4.x, GDScript with static typing (C# when the repo is a .NET project), scene/node composition + loose coupling ("call down, signal up"), data-driven via `Resource`, gdUnit4 tests, gdtoolkit format/lint
- **Unit Tests**: Written by frontend/backend agents themselves (TDD), new code 100% coverage
- **E2E Tests**: Written by QA agent (Playwright for web, the engine's scene runner for Godot), verifies all spec WHEN/THEN scenarios
- **Language**: Traditional Chinese communication, English code and comments
- **Commits**: Each group = one reviewable commit. Final messages follow `conventional-commits` skill (`skills/conventional-commits/SKILL.md`) rules (no task numbers, no attribution blocks)

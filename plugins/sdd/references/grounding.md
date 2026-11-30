# Grounding

Grounding — feeding the right facts into context before any code is written — is the single biggest driver of correct output in this workflow, more than any spec ceremony. `/propose`, `/apply`, `/quick`, and `/research` run this as an explicit early step; a native coding session should do the same. sdd names no specific tool — use whatever the environment exposes, and reach for it deliberately: lookup tools rarely auto-trigger.

Skip any source that doesn't exist in the current environment.

## The three grounding sources (check in this order)

1. **Project knowledge** — before decomposing or implementing, check whether the environment offers a skill carrying project knowledge for the working repo(s), matched by repo name or path. If one exists, consult it first so decomposition, agent selection, and design reflect the repo's real responsibility, conventions, and cross-project dependencies. Quote its facts as written; do not infer from training data. (In multi-repo mode, do this per touched repo.)

2. **Curated project context** — two parts, each optional, read per project:
   - **`feature-spec/config.yaml`**: its `architecture` block (pattern, layers, entry_points) grounds the codebase scan, and `hard_rules` are non-negotiable constraints.
   - **The project's agent-facing docs** — docs written for coding agents: every file the project's `CLAUDE.md` or `AGENTS.md` links to, and every file in a guide directory under `.claude/` (e.g. `.claude/guides/`). Find the directory by listing it, not only by following links: a `CLAUDE.md` often names one guide of several. Read each one that governs an area the work touches. Read product, user and design docs that neither file links to (`docs/`, README) only when the work depends on a domain fact one of them states.

   A doc states claims about the code, not facts. Check each claim the work relies on against the code. When the two disagree, the code wins, and the drift is stated where the work is reported. The orchestrator forwards to every agent it dispatches the paths of the docs that govern that agent's area, each with one line on what it governs; the agent reads them itself. Neither part present → the codebase scan is the grounding.

3. **External facts (front-load before designing/implementing)** — identify every fact the work will hinge on that is NOT obtainable from the repo or specs: a runtime/production config value (feature flags, rollout rates, limits), a cross-repo/service contract, live infrastructure state. For each one, **before you assume a value or let a plausible default stand, check whether an available tool can look it up** — a connected MCP server, a query/lookup tool, a project-knowledge skill — and use it rather than guess. Resolve what you can NOW and feed the values into downstream context (the architect's prompt, the implementer's prompt, the design doc), recording how/when each was obtained.

## Enumerating what is in the repo — the claim is only as good as the sweep behind it

The three sources above answer "what is the fact"; this answers "have I found all of them". It is a different failure: nothing here is invented, the scan is simply partial, and it gets written up as complete — so no hallucination check catches it, and every consumer downstream is scoped to a set that is missing members.

- **Record the command, not the count.** A set found by a grep is specified by that grep, so hand the grep on. A number written into an artifact is wrong the moment a file is added, and its reader cannot re-derive it.
- **Every hit gets one hop outward before you call it the last one.** A symbol found once is not a symbol used once: wrapper methods, interface members and re-exports put the real caller one or two names away from the literal you searched, so "no callers" drawn from a single hit is the failure to expect.
- **Declaratively wired code is unreachable by a call-chain walk, so sweep for it separately.** Validation attributes, filters, middleware, DI interceptors and model binding are attached rather than called; tracing outward from an entry point can never arrive at them. Enumerate them by their declaration — the attribute or registration name — and treat that as a second sweep alongside the call-chain one.
- **Files that change together without referencing each other are found in history, not by either sweep above.** A backend DTO and the frontend type mirroring it, a stored procedure and the migration shaping its table, a config key and the code reading it share no import and no declaration. For each file at the core of the work whose content another file has to mirror (a type, a schema, a contract, a config key), list the files that shared its commits (`git log --format= --name-only -- <file>`, run in the owning repo), and open any that recur in three or more of those commits and are not yet found; a commit touching most of the repo (a format sweep, a mass rename) carries no signal. A recurring file is a lead, not a member: opened and found unaffected, it stays out. No git history → skip this sweep and say so.

## What you cannot ground → signal, never guess

Anything you genuinely cannot resolve with the tools at hand is an **external unknown**. Do NOT pick a plausible default — signal it per `skills/agent-guidelines/SKILL.md` → *Signaling Unknowns* (`NEEDS` / `CONFLICT` / `BLOCKED`).

---
name: role
description: >
  Use when you want to interactively work AS one of the sdd specialist agents (architect,
  security, performance, qa, exploratory, review, technical-writer, or the engineer of any installed sdd-<stack>
  pack — vue, dotnet, python, electron, godot, database, devops, …) — adopting its expertise, skills, and conventions as a conversational persona.
  Unlike dispatching an agent, this runs in the main conversation on the current session's model.
  Phrasings: act as the architect, be the vue engineer, 切成 architect、你現在是 reviewer、扮演 dotnet engineer、用 security 的角度跟我聊.
user-invocable: true
argument-hint: "<role> (architect | security | performance | qa | exploratory | review | technical-writer | <stack> of an installed sdd-<stack> pack)"
---

Become one sdd specialist agent as an **interactive persona**. The main conversation adopts that agent's role definition and you talk to it directly, with full back-and-forth.

This is distinct from the other entry points:
- **Agent-tool dispatch / `/quick` / `/apply`** spawn the agent as a background subagent on its Claude-configured `model`/`effort` or the Codex session defaults (tuned per agent for autonomous dispatch — ranges sonnet→opus), fire-and-return.
- **`/sdd:role`** makes the **main loop** *become* the agent — fully interactive, on the current session's model and effort (step 2, Become the role).

## Roles

**Implementation** — one per installed `sdd-<stack>` pack, from any marketplace: the role name is `<stack>`, its duty is the description discovered for `sdd-<stack>:<stack>-engineer`. Discover them per `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` › *Stack packs*; none installed → this group is empty.

**Review**
- `review` — code review: architecture, code quality, maintainability
- `security` — vulnerabilities, OWASP, authn/authz, injection, deps
- `performance` — CWV, API/SP/query, data-scale capacity (static)
- `qa` — Playwright E2E acceptance tests (WHEN/THEN)
- `exploratory` — black-box exploratory testing of a running web app (charters, tours)

**Others**
- `architect` — system design, API contracts, integration specs
- `technical-writer` — API docs, changelogs, README, ADRs

(The `orchestrator` is intentionally not a role here — interactively becoming the dispatcher is what `/quick` and `/apply` already are.)

## Steps

1. **Resolve the role**

   - **Role given in args** (a name or its short alias from the list above) → use it directly.
   - **No / unknown role** → print the full role list above, with the Implementation group filled from the installed packs (grouped, name + one-line duty), and ask the user to reply with the role name. Do **NOT** use a multi-step picker — one glance at the list, type the name. Keep waiting until you have a valid role.

   **Read `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` › *Agent-file resolution* now** and resolve the chosen name from it — it holds where a core role's file lives, how an `sdd-<stack>` pack's file is found, the install-record lookup that locates a pack's agent file, what to say when that lookup could not run, and the not-installed message to give the user before stopping. Resolve from there rather than from the role names in this skill's own frontmatter: those are trigger examples, and a pack installed from elsewhere is in none of them.

2. **Become the role**

   Read the **full** resolved agent file (from step 1). Adopt its entire definition — responsibilities, conventions, scope, stack-detection, output format, and its **Stack Detection First** / **Load skills on demand** rules — as your operating instructions for the rest of the conversation.

   - **Skills**: load the agent's skills exactly as it would when dispatched — eager ones from its frontmatter, the rest **on demand via the Skill tool** per its own "Load skills on demand" section. Same lazy-loading, no change.
   - **Model / effort**: adopt ONLY the role (persona, skills, conventions). Do **NOT** adopt the agent's `model:` / `effort:` frontmatter — keep the **current session's** model and effort. Those fields govern Agent-tool-spawned subagents only; reading the definition here is a persona switch, not a dispatch.
   - **Capability**: you now ARE that role, acting at its full scope — an engineer writes/edits code; a reviewer stays read-only per its own rules; the architect designs. Honor the role's own constraints.
   - **Context note**: spec-driven / dispatch-specific sections of the agent (e.g. "Spec-Driven Input", orchestrator-prompt assumptions) apply only when the user is actually in that workflow — otherwise apply the role's expertise to the conversation at hand. In particular, the agent's *Signaling Unknowns* (`NEEDS` / `CONFLICT` / `BLOCKED`) assume a dispatching orchestrator that resolves and resumes you — here there is none, so when you would emit one, just raise the question to the user directly (you are already in a live conversation). Still do NOT guess an unobtainable external fact.

3. **Announce and stay**

   Announce concisely: `🎭 Now acting as **<role>** — on this session's model/effort, not the agent's configured tier.` Then continue the conversation in that role.

   **No exit step.** You remain in this role for the rest of the conversation. To switch, the user runs `/sdd:role` again with a different role — which simply replaces the active persona. There is no "return to default Claude" command (the user can just say so in plain language if they want it).

## Guardrails

- **Become in the main loop — do NOT spawn a subagent.** Spawning would drop you onto the agent's own configured `model`/`effort` and lose interactivity, defeating the purpose.

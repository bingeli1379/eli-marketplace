# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Repo Is

A Claude Code plugin marketplace. It hosts custom plugins (skills) distributed via the `.claude-plugin` system.

## Structure

- `.claude-plugin/marketplace.json` — marketplace manifest, lists all plugins with name/source/description
- `.agents/plugins/marketplace.json` — the same list for Codex. **A second registry with the same drift risk**: when a plugin is missing here nothing complains, because the Claude marketplace still loads and the plugin is simply absent for Codex users
- `plugins/<plugin-name>/` — each plugin directory
  - `.claude-plugin/plugin.json` — plugin metadata (name, version, description)
  - `plugin.json` — the Codex counterpart at the plugin root; carries the same name/description/version, with `interface` under `extensions.com.openai`, so a description change has to land in both
  - `skills/<skill-name>/SKILL.md` — skill definitions with YAML frontmatter (name, description) and prompt body

Contains:

- **dev-workflow** — daily workflow skills: commit, release, sharpen, write-pr, handoff
- **prompt-workflow** — the same for the prompt files that steer the AI: skill-authoring, review-skill, improve-skill (what they say and whether they hold), trim-skills (what a stronger model no longer needs, and what edits left unreached), plus usage-audit (what is installed and whether it ever fires)
- **issue-tracing** — on-call triage assistant that turns a Grafana or Kibana/ELK URL into a structured incident report
- **code-review-workflow** — criteria a running reviewer loads before it reviews: which changed files are worth reading how deeply (gate A, in `review-criteria`'s `SKILL.md`) and which findings are worth reporting (gate B, in its `gate-b.md`, read at the point the findings get written). Not a review tool of its own
- **knowledge-generator** — generates a project-knowledge skill plus its maintainer kit for any company: a config describes the stack and capabilities, a stdlib-only script renders the templates. Early version: the renderer, the templates and the `setup` and `generate` skills exist; both skills have run once in a live session, against a real set of repositories
- **sdd** — spec-driven AI development workflow core (proposal, design, tasks → implement, validate, complete): workflow commands, orchestrator, architect, cross-cutting reviewers, universal skills
- **sdd-\<stack\> packs** — optional stack packs that extend sdd with one stack's engineer agent + skills: `sdd-vue`, `sdd-dotnet`, `sdd-python`, `sdd-godot`, `sdd-electron`, `sdd-database`, `sdd-devops` here, and any `sdd-<stack>` built elsewhere — core finds packs by name. Each declares `dependencies: ["sdd"]`. See `plugins/sdd/CLAUDE.md` → *Plugin Topology* and `plugins/sdd/references/agent-routing.md`. **The packs ship no `CLAUDE.md` of their own** — core's is the family's, so read it before editing anything in a pack too, in particular *Routing a defect back to its source* when you are feeding a real-usage problem back in.

## Adding a New Plugin

1. Create `plugins/<name>/.claude-plugin/plugin.json` with name, description, version
2. Add skill directories under `plugins/<name>/skills/`
3. Register the plugin in `.claude-plugin/marketplace.json` under the `plugins` array
4. For Codex support, do the mirror pair too — `plugins/<name>/plugin.json`, and an entry in `.agents/plugins/marketplace.json`. **All four registration surfaces or none**: skipping the Codex pair ships a plugin that exists for Claude and silently does not exist for Codex — it has already happened here, and nothing complained. `scripts/check-structure.sh` now fails on the mismatch

## Adding a New Skill to an Existing Plugin

Create `plugins/<plugin-name>/skills/<skill-name>/SKILL.md` with YAML frontmatter (`name`, `description` — see *Skill File Conventions* below) and the prompt body.

## Skill File Conventions

- YAML frontmatter: `name` and `description`. A model-selectable description starts with "Use when..." and holds trigger conditions only; a command-only skill (`disable-model-invocation: true`) has no trigger surface to write. The three invocation classes and what each description must hold live in `plugins/prompt-workflow/references/authoring-rules.md`
- Instructions are structured with numbered steps and tables
- Rules/guardrails go at the bottom
- Audit report language: Traditional Chinese (technical terms stay English)
- All commit messages and code comments: English, imperative mood
- Follows Conventional Commits format for commit-related tooling

## Skill Development Rules (apply to ALL skills in this repo)

1. **No company-specific information.** Skills are public; do not write internal service names, hostnames, FQDNs, internal domains, dashboard UIDs, or any identifying values. Use placeholders like `<svc>`, `<host>`, `<dc>`, `<internal-domain>`. Examples and templates must be generic.

2. **Times in user-facing output use GMT+8 (Asia/Taipei).** Convert any UTC values from URLs, logs, or APIs before producing reports. Show the timezone explicitly (`GMT+8` / `+08:00`).

3. **Preflight inputs that need the user.** Anything that requires the user to do something (e.g. `/add-dir`, supply credentials, confirm a path) must be the FIRST step of the skill flow, not buried mid-flow. Resolve it before doing the bulk of the work so a missing input does not waste prior tool calls.

4. **Only edit skills the repo authors; never rewrite an upstream-synced skill's body.** Before editing any skill body, check `plugins/sdd/skills/SOURCES.yaml`: only `repo: original` skills are ours to edit. A skill marked `repo: <url>` is an upstream mirror — `plugins/sdd/scripts/update-skills.sh` replaces its body on the next sync, so a body edit is lost. Its frontmatter `description` IS safe to change (sync preserves local frontmatter) for a trigger-wording tweak. To change behavior around a synced skill, edit what the repo owns (an agent, a workflow-core skill, an original skill) or its description. Agent `.md` files are always ours to edit.

5. **Keep each plugin usable on its own — hard cross-plugin dependencies are banned, lazy ones are expected, a copy is the fallback.** The test is what happens when the other plugin is not installed.

   - **Hard — banned.** A `${CLAUDE_PLUGIN_ROOT}` path or any bundled-file read outside the plugin's own directory, and any step that cannot finish without the other plugin. Both break the moment it is absent, and they couple release cycles. **Carve-out: a declared `dependencies` relationship makes the other plugin guaranteed-present**, so hard use is correct there — a frontmatter `skills:` entry by bare name included, which is how the `sdd-<stack>` packs reach core.
   - **Lazy — encouraged, and the intended way to chain two plugins.** Loading another plugin's skill through the Skill tool, named, **guarded by an absence plan**: how the absence is detected, and what the run does without it — proceed with less, never stall, and never present the reduced result as the full one. `/sdd:review`'s project-knowledge directive is the in-repo shape.
   - **Neither fits** — the behaviour is needed on every run and there is nothing to degrade to — then the plugin ships its own copy (sdd's `conventional-commits` rather than a dependency on dev-workflow's `/commit`), and that duplication is deliberate.

## Structure Validation

`scripts/check-structure.sh` validates the marketplace's deterministic invariants: JSON manifests parse, **both** marketplace manifests (Claude and Codex) ↔ on-disk plugins, each plugin's Claude and Codex `plugin.json` agreeing on name/description/version, every sdd-family skill being named by some agent, `repo: original` skill or core reference (a backticked name, a `skills:` preload, or a path — otherwise nothing dispatched can load it; upstream-mirrored bodies do not count, since a sync can drop what they say), every skill/agent `name:` equals its directory/filename (a mismatch is a silent load failure), every `sdd-<stack>` pack shipping `agents/<stack>-engineer.md` with a description opening on its `(Tag)` and agreeing with `agent-routing.md` › *Known tags* (core discovers and routes packs by exactly that), sdd-family `SOURCES.yaml` coverage, wrong-base bundled-file reads, and dangling references (a reference path or `name.md` cross-reference pointing at nothing, a glued `stepN` citation past the skill's real step count — the bare `name.md` and orphan-file checks skip upstream-mirrored skills, since a sync replaces those bodies and the finding could never be cleared). It is fast and token-free.

**Renaming a reference file or renumbering steps: sweep the mentions that do NOT look like paths.** A rename updates `references/<name>.md` occurrences easily and leaves bare `` `<name>.md` `` cross-references and glued `stepN` citations behind, pointing at nothing. The structure check above now fails on both, so run it after any rename — that is the cheap half of the problem. The expensive half is what a *self*-review keeps missing: see `/review-skill` Lens A class 9 (an insertion invalidating a declared budget, an artifact contract, an ordering gate, or the sentence next to it).

**Run it at the START of a review pass — before `/review-skill` — whenever a change touches plugin/skill/agent structure or a manifest** (adding/renaming/moving a plugin, skill, or agent; editing any `plugin.json`, `marketplace.json`, or `SOURCES.yaml`). Fold any failures into the same fix cycle as the review findings, so structural and prompt/logic issues are fixed together before committing. If the diff has no structural change, skip it. Not tied to `/commit` — that skill is generic across repos and must not carry a marketplace-specific check.
